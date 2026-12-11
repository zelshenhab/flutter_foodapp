import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a store rating at happy moments: right after the customer's 3rd
/// successful order (and once more after the 8th). Uses the system rating
/// window (Google Play in-app review / App Store SKStoreReviewController),
/// so the customer rates without leaving the app. The system may decide not
/// to show it (e.g. it was shown recently) — that's expected.
class RateApp {
  RateApp._();

  static const _ordersKey = 'rate_app_paid_orders';
  static const _askedKey = 'rate_app_asked_at';
  static const askAfter = [3, 8];

  /// Call when an order's payment succeeded. Returns true if the rating
  /// window was requested.
  static Future<bool> onOrderPaid(int orderId, {InAppReview? review}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orders = prefs.getStringList(_ordersKey) ?? <String>[];
      if (orders.contains('$orderId')) return false; // same order shown twice
      orders.add('$orderId');
      await prefs.setStringList(_ordersKey, orders);

      final asked = prefs.getStringList(_askedKey) ?? <String>[];
      final count = orders.length;
      final milestone = askAfter.lastWhere((n) => n <= count, orElse: () => 0);
      if (milestone == 0 || asked.contains('$milestone')) return false;

      final r = review ?? InAppReview.instance;
      if (!await r.isAvailable()) return false;
      await prefs.setStringList(_askedKey, [...asked, '$milestone']);
      await r.requestReview();
      return true;
    } catch (e) {
      debugPrint('Rate app skipped: $e');
      return false;
    }
  }
}
