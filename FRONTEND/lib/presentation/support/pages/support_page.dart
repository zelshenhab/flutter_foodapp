import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/core/utils/launchers.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import '../bloc/support_bloc.dart';
import '../data/support_inbox.dart';
import 'my_tickets_page.dart';
import '../bloc/support_event.dart';
import '../bloc/support_state.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SupportBloc()..add(SupportStarted()),
      child: const _SupportView(),
    );
  }
}

class _SupportView extends StatefulWidget {
  const _SupportView();

  @override
  State<_SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<_SupportView> {
  final _msgCtrl = TextEditingController();
  final _orderCtrl = TextEditingController();

  static const _topicKeys = ['order_issue', 'refund', 'payment', 'other'];

  String _topicLabel(AppLocalizations l10n, String key) {
    switch (key) {
      case 'refund':
        return l10n.topicRefund;
      case 'payment':
        return l10n.topicPayment;
      case 'other':
        return l10n.topicOther;
      default:
        return l10n.topicOrderIssue;
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _orderCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.support)),
      body: BlocConsumer<SupportBloc, SupportState>(
        listenWhen: (prev, curr) =>
            prev.successTicketId != curr.successTicketId ||
            prev.error != curr.error,
        listener: (context, state) {
          if (state.successTicketId != null) {
            AppToast.success(context, l10n.ticketSent(state.successTicketId!));
            SupportInbox.refresh();
            _msgCtrl.clear();
            _orderCtrl.clear();
            FocusScope.of(context).unfocus();
          }
          if (state.error != null) {
            AppToast.error(context, l10n.ticketSendFailed);
          }
        },
        builder: (context, state) {
          // Contacts are edited in the admin dashboard → Settings.
          final cfg = context.watch<AppConfigCubit>().state;
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              const _Hero(),
              // Call / WhatsApp / Email as three big buttons.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.call_rounded,
                        label: l10n.callUs,
                        tooltip: cfg.supportPhone,
                        onTap: () => openTel(cfg.supportPhone),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.chat_rounded,
                        label: 'WhatsApp',
                        tooltip: cfg.supportPhone,
                        onTap: () => openWhatsApp(
                          cfg.supportPhone,
                          message: l10n.whatsappHello,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ContactButton(
                        icon: Icons.mail_rounded,
                        label: 'Email',
                        tooltip: cfg.supportEmail,
                        onTap: () =>
                            openEmail(cfg.supportEmail, subject: l10n.support),
                      ),
                    ),
                  ],
                ),
              ),
              const _MyMessagesEntry(),
              _SectionTitle(
                icon: Icons.edit_note_rounded,
                text: l10n.writeToSupport,
              ),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(l10n.topic),
                    const SizedBox(height: 8),
                    // Topics as chips: one tap instead of a dropdown.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final k in _topicKeys)
                          _TopicChip(
                            label: _topicLabel(l10n, k),
                            icon: _topicIcon(k),
                            selected: state.topic == k,
                            onTap: () => context.read<SupportBloc>().add(
                              SupportTopicChanged(k),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _label(l10n.orderNumberOptional),
                    const SizedBox(height: 8),
                    _darkField(
                      _orderCtrl,
                      hint: l10n.orderNumberHint,
                      icon: Icons.receipt_long_rounded,
                      keyboardType: TextInputType.number,
                      onChanged: (v) => context.read<SupportBloc>().add(
                        SupportOrderChanged(v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _label(l10n.message),
                    const SizedBox(height: 8),
                    _darkField(
                      _msgCtrl,
                      hint: l10n.describeProblem,
                      maxLines: 5,
                      minLines: 4,
                      onChanged: (v) => context.read<SupportBloc>().add(
                        SupportMessageChanged(v),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: state.canSubmit
                            ? () => context.read<SupportBloc>().add(
                                SupportSubmitted(),
                              )
                            : null,
                        child: state.sending
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.send_rounded, size: 18),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      l10n.send,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
              _SectionTitle(icon: Icons.help_outline_rounded, text: l10n.faq),
              _card(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    _FaqItem(q: l10n.faqChangeOrderQ, a: l10n.faqChangeOrderA),
                    const Divider(height: 1, color: AppColors.border),
                    _FaqItem(q: l10n.faqPaymentQ, a: l10n.faqPaymentA),
                    const Divider(height: 1, color: AppColors.border),
                    _FaqItem(q: l10n.faqDeliveryQ, a: l10n.faqDeliveryA),
                    const Divider(height: 1, color: AppColors.border),
                    _FaqItem(q: l10n.faqPromoQ, a: l10n.faqPromoA),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  IconData _topicIcon(String key) {
    switch (key) {
      case 'refund':
        return Icons.currency_exchange_rounded;
      case 'payment':
        return Icons.credit_card_rounded;
      case 'other':
        return Icons.more_horiz_rounded;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  Widget _label(String text) => Text(
    text,
    style: const TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 13,
      color: AppColors.textMuted,
    ),
  );

  Widget _card({required Widget child, EdgeInsets? padding}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }

  Widget _darkField(
    TextEditingController c, {
    String? hint,
    IconData? icon,
    int maxLines = 1,
    int? minLines,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    final radius = BorderRadius.circular(14);
    return TextField(
      controller: c,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: keyboardType,
      textCapitalization: maxLines > 1
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: icon == null
            ? null
            : Icon(icon, size: 20, color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.accent, width: 1.4),
        ),
      ),
    );
  }
}

/// Gold logo with "How can we help?" at the top of the page.
class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.card,
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  blurRadius: 30,
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/logo_gold.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.support_agent_rounded,
                size: 40,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.supportHeroTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.supportHeroSub,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  const _ContactButton({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.card,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.14),
                  ),
                  child: Icon(icon, color: AppColors.accent, size: 22),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SectionTitle({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TopicChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.16)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_rounded : icon,
                size: 16,
                color: selected ? AppColors.accent : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.accent : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  final String q;
  final String a;
  const _FaqItem({required this.q, required this.a});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      // No extra lines above / below an open item.
      shape: const Border(),
      collapsedShape: const Border(),
      collapsedIconColor: AppColors.textMuted,
      iconColor: AppColors.accent,
      textColor: AppColors.accent,
      collapsedTextColor: AppColors.text,
      title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              a,
              style: const TextStyle(color: AppColors.textMuted, height: 1.45),
            ),
          ),
        ),
      ],
    );
  }
}

/// "My messages" row (signed-in customers): opens the conversations, with a
/// badge when the shop has answered something not read yet.
class _MyMessagesEntry extends StatefulWidget {
  const _MyMessagesEntry();

  @override
  State<_MyMessagesEntry> createState() => _MyMessagesEntryState();
}

class _MyMessagesEntryState extends State<_MyMessagesEntry> {
  bool _loggedIn = false;

  @override
  void initState() {
    super.initState();
    AuthSession.isLoggedIn().then((v) {
      if (mounted) setState(() => _loggedIn = v);
    });
    SupportInbox.refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loggedIn) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Card(
      color: AppColors.accent.withValues(alpha: 0.08),
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyTicketsPage()),
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.accent.withValues(alpha: 0.16),
          ),
          child: const Icon(Icons.forum_rounded, color: AppColors.accent),
        ),
        title: Text(
          l10n.myMessages,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          l10n.myMessagesHint,
          style: const TextStyle(color: AppColors.textMuted),
        ),
        trailing: ValueListenableBuilder<int>(
          valueListenable: SupportInbox.unread,
          builder: (_, n, __) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (n > 0) UnreadBadge(count: n),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small gold count bubble.
class UnreadBadge extends StatelessWidget {
  final int count;
  const UnreadBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$count',
        style: const TextStyle(
          color: AppColors.background,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
