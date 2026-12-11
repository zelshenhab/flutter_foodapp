import 'package:equatable/equatable.dart';

/// One line of the customer's points history (from /loyalty/info).
class LoyaltyEntry extends Equatable {
  /// welcome, earned, redeemed, admin_adjustment, earned_reversed,
  /// redeemed_refund (see the server's loyalty.service).
  final String type;
  final int points;
  final int? orderId;
  final String description;
  final DateTime? createdAt;

  const LoyaltyEntry({
    required this.type,
    required this.points,
    this.orderId,
    this.description = '',
    this.createdAt,
  });

  factory LoyaltyEntry.fromJson(Map<String, dynamic> j) => LoyaltyEntry(
        type: '${j['type'] ?? ''}',
        points: (j['points'] is num) ? (j['points'] as num).toInt() : 0,
        orderId: (j['referenceid'] ?? j['referenceId']) is num
            ? ((j['referenceid'] ?? j['referenceId']) as num).toInt()
            : null,
        description: '${j['description'] ?? ''}'.trim(),
        createdAt: DateTime.tryParse('${j['createdAt'] ?? ''}')?.toLocal(),
      );

  @override
  List<Object?> get props => [type, points, orderId, description, createdAt];
}
