import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';

import '../data/support_inbox.dart';
import '../models/support_ticket.dart';
import 'my_tickets_page.dart';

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

  @override
  void initState() {
    super.initState();
    SupportInbox.markSeen(_ticket).then((_) => SupportInbox.refresh());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final t = await SupportInbox.reply(_ticket.id, text);
      if (!mounted) return;
      _ctrl.clear();
      setState(() => _ticket = t);
    } catch (_) {
      if (mounted) AppToast.error(context, context.l10n.ticketSendFailed);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final msgs = _ticket.messages;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${supportTopicLabel(l10n, _ticket.topic)} · #${_ticket.id}',
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              // Newest at the bottom, list starts scrolled to it.
              reverse: true,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              itemCount: msgs.length + (_ticket.orderId == null ? 0 : 1),
              itemBuilder: (_, i) {
                if (i == msgs.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Center(
                      child: Text(
                        l10n.orderNumber(_ticket.orderId!),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  );
                }
                return _Bubble(msg: msgs[msgs.length - 1 - i]);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: l10n.typeReply,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton.filled(
                    tooltip: l10n.send,
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final SupportMessage msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final mine = !msg.fromAdmin;
    final radius = BorderRadiusDirectional.only(
      topStart: const Radius.circular(16),
      topEnd: const Radius.circular(16),
      bottomStart: Radius.circular(mine ? 16 : 4),
      bottomEnd: Radius.circular(mine ? 4 : 16),
    );
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: mine
                ? AppColors.accent.withValues(alpha: 0.16)
                : AppColors.card,
            borderRadius: radius,
            border: Border.all(
              color: mine
                  ? AppColors.accent.withValues(alpha: 0.35)
                  : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    context.l10n.supportTeam,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              Text(msg.text, style: const TextStyle(height: 1.35)),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  formatDateTime(msg.createdAt),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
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
