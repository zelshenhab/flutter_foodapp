import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter/material.dart';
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
    const border = AppColors.border;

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
          }
          if (state.error != null) {
            AppToast.error(context, l10n.ticketSendFailed);
          }
        },
        builder: (context, state) {
          // Contacts are edited in the admin dashboard → Settings.
          final cfg = context.watch<AppConfigCubit>().state;
          return ListView(
            children: [
              const _MyMessagesEntry(),
              _sectionCard(
                title: l10n.contactUs,
                child: Column(
                  children: [
                    _contactTile(
                      icon: Icons.call,
                      title: l10n.callUs,
                      subtitle: cfg.supportPhone,
                      onTap: () => openTel(cfg.supportPhone),
                    ),
                    const Divider(color: border),
                    _contactTile(
                      icon: Icons.chat,
                      title: 'WhatsApp',
                      subtitle: cfg.supportPhone,
                      onTap: () => openWhatsApp(
                        cfg.supportPhone,
                        message: l10n.whatsappHello,
                      ),
                    ),
                    const Divider(color: border),
                    _contactTile(
                      icon: Icons.email_outlined,
                      title: 'Email',
                      subtitle: cfg.supportEmail,
                      onTap: () =>
                          openEmail(cfg.supportEmail, subject: l10n.support),
                    ),
                  ],
                ),
              ),
              _sectionCard(
                title: l10n.faq,
                child: Column(
                  children: [
                    _FaqItem(q: l10n.faqChangeOrderQ, a: l10n.faqChangeOrderA),
                    _FaqItem(q: l10n.faqPaymentQ, a: l10n.faqPaymentA),
                    _FaqItem(q: l10n.faqDeliveryQ, a: l10n.faqDeliveryA),
                    _FaqItem(q: l10n.faqPromoQ, a: l10n.faqPromoA),
                  ],
                ),
              ),
              _sectionCard(
                title: l10n.writeToSupport,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.topic,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _darkDropdown(
                      value: state.topic,
                      onChanged: (v) => context.read<SupportBloc>().add(
                        SupportTopicChanged(v!),
                      ),
                      items: _topicKeys,
                      labelOf: (k) => _topicLabel(l10n, k),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.orderNumberOptional,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _darkField(
                      _orderCtrl,
                      hint: l10n.orderNumberHint,
                      onChanged: (v) => context.read<SupportBloc>().add(
                        SupportOrderChanged(v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.message,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _darkField(
                      _msgCtrl,
                      hint: l10n.describeProblem,
                      maxLines: 4,
                      onChanged: (v) => context.read<SupportBloc>().add(
                        SupportMessageChanged(v),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 44,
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
                                ),
                              )
                            : Text(l10n.send),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      // Same card look as the profile (radius 16, thin border).
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }

  Widget _contactTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.accent),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget _darkField(
    TextEditingController c, {
    String? hint,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      onChanged: onChanged,
      style: const TextStyle(color: AppColors.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.textMuted),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }

  Widget _darkDropdown({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required String Function(String) labelOf,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox(),
        dropdownColor: AppColors.surface,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(labelOf(e))))
            .toList(),
        onChanged: onChanged,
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
      collapsedIconColor: AppColors.textMuted,
      iconColor: Theme.of(context).colorScheme.primary,
      title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600)),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(a, style: const TextStyle(color: AppColors.textMuted)),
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
      color: AppColors.card,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MyTicketsPage()),
        ),
        leading: const Icon(Icons.forum_outlined, color: AppColors.accent),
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
