import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/list_skeleton.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';

import '../data/support_inbox.dart';
import '../models/support_ticket.dart';
import 'ticket_chat_page.dart';
import '../../common/widgets/gold_refresh.dart';

String supportTopicLabel(AppLocalizations l10n, String key) {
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

/// "My messages": every support request with the shop's answers.
class MyTicketsPage extends StatefulWidget {
  const MyTicketsPage({super.key});

  @override
  State<MyTicketsPage> createState() => _MyTicketsPageState();
}

class _MyTicketsPageState extends State<MyTicketsPage> {
  List<SupportTicket>? _tickets;
  Set<int> _unread = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await SupportInbox.load();
      final unread = <int>{};
      for (final t in list) {
        if (await SupportInbox.isUnread(t)) unread.add(t.id);
      }
      if (!mounted) return;
      setState(() {
        _tickets = list;
        _unread = unread;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _open(SupportTicket t) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TicketChatPage(ticket: t)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tickets = _tickets;
    Widget body;
    if (tickets == null && _error == null) {
      body = const CardListSkeleton(count: 4, withFooter: false);
    } else if (tickets == null) {
      body = RefreshableStatus(
        onRefresh: _load,
        child: StatusView.error(
          message: _error!,
          actionLabel: l10n.retry,
          onAction: _load,
        ),
      );
    } else if (tickets.isEmpty) {
      body = RefreshableStatus(
        onRefresh: _load,
        child: StatusView(
          icon: Icons.forum_outlined,
          message: l10n.noMessagesYet,
        ),
      );
    } else {
      body = GoldRefresh(
        onRefresh: _load,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 10),
          itemCount: tickets.length,
          itemBuilder: (_, i) => FadeSlideIn(
            index: i,
            child: _TicketCard(
              ticket: tickets[i],
              unread: _unread.contains(tickets[i].id),
              onTap: () => _open(tickets[i]),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myMessages)),
      body: body,
    );
  }
}

class _TicketCard extends StatelessWidget {
  final SupportTicket ticket;
  final bool unread;
  final VoidCallback onTap;

  const _TicketCard({
    required this.ticket,
    required this.unread,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final last = ticket.last;
    final answered = last?.fromAdmin ?? false;
    final (label, color) = ticket.closed
        ? (l10n.ticketClosed, AppColors.textMuted)
        : answered
        ? (l10n.replied, AppColors.accent)
        : (l10n.awaitingReply, AppColors.textMuted);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: PressableScale(
        pressedScale: 0.98,
        child: Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: unread
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (unread) ...[
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          '${supportTopicLabel(l10n, ticket.topic)} · #${ticket.id}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatDateTime(ticket.updatedAt),
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  if (last != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      last.fromAdmin
                          ? '${l10n.supportTeam}: ${last.text}'
                          : last.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: unread ? AppColors.text : AppColors.textMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
