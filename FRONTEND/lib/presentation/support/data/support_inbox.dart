import 'package:flutter/foundation.dart';
import 'package:flutter_foodapp/core/api_client.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/support_ticket.dart';

/// The customer's support conversations ("My messages") and how many of them
/// have an answer they haven't opened yet.
class SupportInbox {
  SupportInbox._();

  /// Tickets with an unread answer; drives the badges.
  static final unread = ValueNotifier<int>(0);

  static String _seenKey(int id) => 'support_seen_$id';

  static Future<List<SupportTicket>> load() async {
    final res = await dio.get('/support/tickets');
    final list = ((res.data as Map)['data'] as List? ?? const [])
        .whereType<Map>()
        .map((m) => SupportTicket.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    await _recount(list);
    return list;
  }

  /// Quietly updates the badge (signed-in customers only; errors ignored).
  static Future<void> refresh() async {
    try {
      if (!await AuthSession.isLoggedIn()) {
        unread.value = 0;
        return;
      }
      await load();
    } catch (e) {
      debugPrint('Support inbox refresh skipped: $e');
    }
  }

  static Future<bool> isUnread(SupportTicket t) async {
    final at = t.lastAdminAt;
    if (at == null) return false;
    final prefs = await SharedPreferences.getInstance();
    final seen = DateTime.tryParse(prefs.getString(_seenKey(t.id)) ?? '');
    return seen == null || at.isAfter(seen);
  }

  static Future<void> markSeen(SupportTicket t) async {
    final at = t.lastAdminAt;
    if (at == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_seenKey(t.id), at.toIso8601String());
  }

  static Future<void> _recount(List<SupportTicket> list) async {
    var n = 0;
    for (final t in list) {
      if (await isUnread(t)) n++;
    }
    unread.value = n;
  }

  static Future<SupportTicket> reply(int ticketId, String message) async {
    final res = await dio.post(
      '/support/tickets/$ticketId/messages',
      data: {'message': message},
    );
    return SupportTicket.fromJson(
      Map<String, dynamic>.from((res.data as Map)['data'] as Map),
    );
  }
}
