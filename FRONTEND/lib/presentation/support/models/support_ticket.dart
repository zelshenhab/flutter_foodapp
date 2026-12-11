class SupportMessage {
  final bool fromAdmin;
  final String text;
  final DateTime createdAt;

  const SupportMessage({
    required this.fromAdmin,
    required this.text,
    required this.createdAt,
  });

  factory SupportMessage.fromJson(Map<String, dynamic> j) => SupportMessage(
    fromAdmin: j['sender'] == 'admin',
    text: (j['message'] ?? '').toString(),
    createdAt:
        DateTime.tryParse('${j['createdAt']}')?.toLocal() ??
        DateTime.fromMillisecondsSinceEpoch(0),
  );
}

class SupportTicket {
  final int id;
  final String topic;
  final String? orderId;
  final bool closed;
  final List<SupportMessage> messages;
  final DateTime updatedAt;

  const SupportTicket({
    required this.id,
    required this.topic,
    this.orderId,
    required this.closed,
    required this.messages,
    required this.updatedAt,
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) {
    final raw = j['messages'];
    final msgs = raw is List
        ? raw
              .whereType<Map>()
              .map((m) => SupportMessage.fromJson(Map<String, dynamic>.from(m)))
              .toList()
        : <SupportMessage>[];
    final order = '${j['orderId'] ?? ''}'.trim();
    return SupportTicket(
      id: (j['id'] as num).toInt(),
      topic: (j['topic'] ?? 'other').toString(),
      orderId: order.isEmpty ? null : order,
      closed: j['status'] == 'closed',
      messages: msgs,
      updatedAt:
          DateTime.tryParse('${j['updatedAt']}')?.toLocal() ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  SupportMessage? get last => messages.isEmpty ? null : messages.last;

  /// Time of the newest answer from the shop, if any.
  DateTime? get lastAdminAt {
    for (final m in messages.reversed) {
      if (m.fromAdmin) return m.createdAt;
    }
    return null;
  }
}
