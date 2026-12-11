import '../repos/loyalty_repository.dart';

/// Loyalty settings the admin can change (points per 1000 ₽), fetched once
/// per app run and shared by the cart and the payment success screen.
class LoyaltyRules {
  LoyaltyRules._();

  static Future<int>? _pointsPerThousand;
  static Future<int>? _maxRedeemPercent;

  /// Max share of an order payable with points (dashboard setting).
  static Future<int> maxRedeemPercent() =>
      _maxRedeemPercent ??= const LoyaltyRepository().getLoyaltyInfo().then(
        (info) {
          final v = (info['settings'] as Map?)?['maxRedeemPercent'];
          return v is num ? v.toInt() : 30;
        },
        onError: (_) => 30,
      );

  static Future<int> pointsPerThousand() =>
      _pointsPerThousand ??= const LoyaltyRepository().getLoyaltyInfo().then(
        (info) {
          final v = (info['settings'] as Map?)?['pointsPerThousand'];
          return v is num ? v.toInt() : 50;
        },
        onError: (_) => 50,
      );

  /// Tests: use a fixed value instead of asking the server.
  static void debugSetPointsPerThousand(int v) =>
      _pointsPerThousand = Future.value(v);

  /// Same formula as the server (loyalty.service: calculatePointsEarned).
  static int earned(num total, int perThousand) =>
      (total / 1000 * perThousand).floor();
}
