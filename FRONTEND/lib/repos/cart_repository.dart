import '../core/api_client.dart';

class CartRepository {
  const CartRepository();

  /// GET /cart  ->  { data: {...} }
  Future<Map<String, dynamic>> getCart() async {
    final res = await dio.get('/cart');
    return Map<String, dynamic>.from(res.data['data'] as Map);
  }

  /// POST /cart/items → the updated cart (`data`), or null from an older
  /// server that only answers with the new row's id.
  Future<Map<String, dynamic>?> addItem({
    required int itemId,
    int quantity = 1,
    List<int>? optionIds,
  }) async {
    final res = await dio.post(
      '/cart/items',
      data: {
        'itemId': itemId,
        'quantity': quantity,
        'optionIds': optionIds ?? [],
      },
    );
    return _cartOf(res.data);
  }

  static Map<String, dynamic>? _cartOf(Object? body) {
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data'] as Map);
    }
    return null;
  }

  /// PATCH /cart/items  (absolute quantity)
  /// Body: { itemId, quantity }
  /// → the updated cart (`data`).
  Future<Map<String, dynamic>?> updateQuantity({
    required int itemId,
    required int quantity,
  }) async {
    final res = await dio.patch(
      '/cart/items',
      data: {'itemId': itemId, 'quantity': quantity},
    );
    return _cartOf(res.data);
  }

  /// DELETE /cart/items/:itemId
  Future<void> removeItem({required int itemId}) async {
    await dio.delete('/cart/items/$itemId');
  }

  /// POST /cart/apply-promo  -> { data: {...} }
  /// Send empty string to clear the promo
  Future<Map<String, dynamic>> applyPromo(String code) async {
    final res = await dio.post('/cart/apply-promo', data: {'code': code});
    return Map<String, dynamic>.from(res.data['data'] as Map);
  }

  Future<Map<String, dynamic>> applyPoints(int points) async {
    final res = await dio.post('/cart/apply-points', data: {'points': points});
    return Map<String, dynamic>.from(res.data['data']);
  }

  Future<Map<String, dynamic>> removePoints() async {
    final res = await dio.delete('/cart/remove-points');
    return Map<String, dynamic>.from(res.data['data']);
  }
}
