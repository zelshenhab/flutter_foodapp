import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:intl/intl.dart';

import '../data/support_inbox.dart';
import '../models/support_ticket.dart';
import 'my_tickets_page.dart';

/// Darker gold of the logo gradient (already used across the app).
const _deepGold = Color.fromARGB(255, 116, 94, 20);

/// One support conversation as chat bubbles, with a reply box.
class TicketChatPage extends StatefulWidget {
  final SupportTicket ticket;
  const TicketChatPage({super.key, required this.ticket});

  @override
  State<TicketChatPage> createState() => _TicketChatPageState();
}

class _TicketChatPageState extends State<TicketChatPage> {
  late SupportTicket _ticket = widget.ticket;
  final _ctrl = TextEditingController();
  bool _sending = false;
  bool _hasText = false;

  /// Messages from this index on arrived while the page was open: they
  /// slide in instead of just appearing.
  late int _seenCount = widget.ticket.messages.length;

  @override
  void initState() {
    super.initState();
    SupportInbox.markSeen(_ticket).then((_) => SupportInbox.refresh());
    _ctrl.addListener(() {
      final has = _ctrl.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    HapticFeedback.lightImpact();
    setState(() => _sending = true);
    try {
      final t = await SupportInbox.reply(_ticket.id, text);
      if (!mounted) return;
      _ctrl.clear();
      setState(() {
        _seenCount = _ticket.messages.length;
        _ticket = t;
      });
    } catch (_) {
      if (mounted) AppToast.error(context, context.l10n.ticketSendFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  /// Oldest → newest: info card, day separators and bubbles that know
  /// whether they start / end a run from the same sender.
  List<Widget> _entries(AppLocalizations l10n) {
    final msgs = _ticket.messages;
    final out = <Widget>[_InfoCard(ticket: _ticket)];
    for (var i = 0; i < msgs.length; i++) {
      final m = msgs[i];
      final prev = i > 0 ? msgs[i - 1] : null;
      final next = i + 1 < msgs.length ? msgs[i + 1] : null;
      final newDay = prev == null || !_sameDay(prev.createdAt, m.createdAt);
      if (newDay) out.add(_DaySeparator(day: m.createdAt));
      final first = newDay || prev.fromAdmin != m.fromAdmin;
      final last =
          next == null ||
          next.fromAdmin != m.fromAdmin ||
          !_sameDay(next.createdAt, m.createdAt);
      Widget bubble = _Bubble(msg: m, first: first, last: last);
      if (i >= _seenCount) bubble = _Appear(key: ValueKey(i), child: bubble);
      out.add(bubble);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final entries = _entries(l10n).reversed.toList();
    final last = _ticket.last;
    final (status, statusColor) = _ticket.closed
        ? (l10n.ticketClosed, AppColors.textMuted)
        : last != null && last.fromAdmin
        ? (l10n.replied, AppColors.success)
        : (l10n.awaitingReply, AppColors.accent);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const _Avatar(size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.supportTeam,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              // Newest at the bottom, list starts scrolled to it.
              reverse: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              itemCount: entries.length,
              itemBuilder: (_, i) => entries[i],
            ),
          ),
          if (_ticket.closed) _ClosedHint(text: l10n.chatClosedHint),
          _Composer(
            controller: _ctrl,
            hint: l10n.typeReply,
            sendTooltip: l10n.send,
            canSend: _hasText && !_sending,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Round gold logo standing for the shop's support team.
class _Avatar extends StatelessWidget {
  final double size;
  const _Avatar({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: AppColors.card,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Image.asset(
        'assets/images/logo_gold.png',
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(
          Icons.support_agent_rounded,
          size: size * 0.55,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

/// Topic, ticket number and linked order, at the start of the conversation.
class _InfoCard extends StatelessWidget {
  final SupportTicket ticket;
  const _InfoCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.forum_rounded,
                  size: 16,
                  color: AppColors.accent,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${supportTopicLabel(l10n, ticket.topic)} · #${ticket.id}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            if (ticket.orderId != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      l10n.orderNumber(ticket.orderId!),
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Today" / "Yesterday" / date pill between days.
class _DaySeparator extends StatelessWidget {
  final DateTime day;
  const _DaySeparator({required this.day});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final label = _sameDay(day, now)
        ? l10n.chatToday
        : _sameDay(day, now.subtract(const Duration(days: 1)))
        ? l10n.chatYesterday
        : formatDate(day);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const Expanded(child: Divider(color: AppColors.border)),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.border)),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final SupportMessage msg;

  /// First / last message of a run from the same sender.
  final bool first;
  final bool last;

  const _Bubble({required this.msg, required this.first, required this.last});

  @override
  Widget build(BuildContext context) {
    final mine = !msg.fromAdmin;
    const big = Radius.circular(18);
    const small = Radius.circular(5);
    // The corners on the sender's side stay tight inside a run, so the
    // bubbles read as one block with a "tail" at the end.
    final radius = BorderRadiusDirectional.only(
      topStart: mine || first ? big : small,
      bottomStart: mine || last ? (mine ? big : small) : small,
      topEnd: !mine || first ? big : small,
      bottomEnd: !mine || last ? (!mine ? big : small) : small,
    );
    final time = _time(msg.createdAt);
    final textColor = mine ? Colors.white : AppColors.text;

    final bubble = Container(
      padding: const EdgeInsets.fromLTRB(13, 9, 11, 7),
      decoration: BoxDecoration(
        gradient: mine
            ? LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [
                  AppColors.accent,
                  Color.lerp(AppColors.accent, _deepGold, 0.45)!,
                ],
              )
            : null,
        color: mine ? null : AppColors.surface,
        borderRadius: radius,
        border: mine ? null : Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!mine && first)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                context.l10n.supportTeam,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          // Short messages keep the time on the same line; long ones push
          // it under the text, at the end.
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 10,
            runSpacing: 2,
            children: [
              Text(
                msg.text,
                style: TextStyle(height: 1.35, fontSize: 15, color: textColor),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 11,
                    color: mine
                        ? Colors.white.withValues(alpha: 0.75)
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Padding(
      padding: EdgeInsets.only(top: first ? 8 : 2),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            // Avatar only next to the last bubble of a run.
            last ? const _Avatar(size: 28) : const SizedBox(width: 28),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.75,
              ),
              child: bubble,
            ),
          ),
          if (mine) const SizedBox(width: 4),
        ],
      ),
    );
  }

  static String _time(DateTime t) {
    try {
      return DateFormat.Hm().format(t.toLocal());
    } catch (_) {
      return formatDateTime(t);
    }
  }
}

/// A just-sent message slides up and fades in.
class _Appear extends StatelessWidget {
  final Widget child;
  const _Appear({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 16), child: c),
      ),
      child: child,
    );
  }
}

class _ClosedHint extends StatelessWidget {
  final String text;
  const _ClosedHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.card,
      child: Row(
        children: [
          const Icon(
            Icons.lock_outline_rounded,
            size: 16,
            color: AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded input with a gold send button that lights up once there's text.
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String sendTooltip;
  final bool canSend;
  final bool sending;
  final VoidCallback onSend;

  const _Composer({
    required this.controller,
    required this.hint,
    required this.sendTooltip,
    required this.canSend,
    required this.sending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    const noBorder = OutlineInputBorder(borderSide: BorderSide.none);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: hint,
                      filled: false,
                      isDense: true,
                      border: noBorder,
                      enabledBorder: noBorder,
                      focusedBorder: noBorder,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: sendTooltip,
                child: Semantics(
                  button: true,
                  enabled: canSend,
                  label: sendTooltip,
                  child: GestureDetector(
                    onTap: canSend ? onSend : null,
                    child: AnimatedScale(
                      scale: canSend || sending ? 1 : 0.9,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutBack,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: canSend || sending
                              ? AppColors.accent
                              : AppColors.card,
                          border: Border.all(
                            color: canSend || sending
                                ? AppColors.accent
                                : AppColors.border,
                          ),
                        ),
                        child: Center(
                          child: sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  Icons.send_rounded,
                                  size: 20,
                                  color: canSend
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                        ),
                      ),
                    ),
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
