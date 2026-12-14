import 'package:flutter/foundation.dart';

// lib/repos/loyalty_repository.dart
import '../core/api_client.dart';

class LoyaltyRepository {
  const LoyaltyRepository();

  Future<Map<String, dynamic>> getLoyaltyInfo() async {
    try {
      final res = await dio.get('/loyalty/info');
      return Map<String, dynamic>.from(res.data['data']);
    } catch (e) {
      debugPrint('Error fetching loyalty info: $e');
      return {
        'points': 0,
        'totalEarned': 0,
        'totalRedeemed': 0,
        'settings': {
          'pointsPerThousand': 50,
          'minRedeemPoints': 100,
          'maxRedeemPercent': 30,
        },
        'transactions': [],
      };
    }
  }
}
