import 'package:flutter/foundation.dart';

import '../../../core/api_client.dart';
import '../models/promo.dart';

/// Active promo codes from the dashboard (GET /promos).
class RealPromosRepo {
  /// Empty list when the request fails, like before.
  static Future<List<Promo>> fetchActive() async {
    try {
      final response = await dio.get('/promos');
      final list = (response.data as Map<String, dynamic>)['data'];
      if (list is! List) return [];
      return list.map((json) {
        return Promo(
          id: (json['id'] as num).toString(),
          title: json['title'] as String,
          description: json['description'] as String? ?? '',
          type: json['type'] == 'percent' ? PromoType.percent : PromoType.fixed,
          amount: (json['value'] as num).toDouble(),
          code: json['code'] as String,
          validTo: json['validTo'] != null
              ? DateTime.tryParse(json['validTo'] as String)
              : null,
          minSubtotal: (json['minSubtotal'] as num?)?.toDouble() ?? 0,
          firstOrderOnly: json['firstOrderOnly'] == true,
        );
      }).toList();
    } catch (e) {
      debugPrint('Error fetching promos: $e');
      return [];
    }
  }
}
