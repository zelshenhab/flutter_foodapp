import 'dart:convert';

import 'package:flutter_foodapp/presentation/orders/models/order_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/api_client.dart';

/// Uses the shared [dio] client so requests get the auth header and the
/// automatic token refresh on 401 (the old private Dio skipped both, so the
/// orders screen broke once the 1h access token expired).
class OrdersRepository {
  const OrdersRepository();

  static const _storage = FlutterSecureStorage();

  Future<void> _ensureLoggedIn() async {
    final refresh = await _storage.read(key: 'refresh_token');
    final token = await _storage.read(key: 'auth_token');
    if ((token == null || token.isEmpty) &&
        (refresh == null || refresh.isEmpty)) {
      throw StateError('Not authenticated');
    }
  }

  dynamic _normalizeBody(dynamic body) {
    // ✅ Some servers return JSON as a string -> decode manually
    if (body is String) {
      return jsonDecode(body);
    }
    return body;
  }

  List<dynamic> _extractList(dynamic body) {
    body = _normalizeBody(body);

    // ✅ Your backend for GET /orders returns: [ ... ]
    if (body is List) return body;

    // ✅ But also support wrapped shapes: { data: [...] } or { orders: [...] }
    if (body is Map<String, dynamic>) {
      final list = body['data'] ?? body['orders'];
      if (list is List) return list;
    }

    throw FormatException('Invalid orders format: ${body.runtimeType}');
  }

  Map<String, dynamic> _extractMap(dynamic body) {
    body = _normalizeBody(body);

    // ✅ Your backend for GET /orders/:id returns: { data: {...} }
    if (body is Map<String, dynamic>) {
      final data = body['data'] ?? body;
      if (data is Map<String, dynamic>) return data;
    }

    throw FormatException('Invalid order detail format: ${body.runtimeType}');
  }

  /// 🔹 Get all orders for current user
  Future<List<OrderModel>> getUserOrders() async {
    await _ensureLoggedIn();
    final response = await dio.get('/orders');
    final list = _extractList(response.data);

    return list
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// 🔹 Get single order detail
  Future<OrderModel> getOrderDetail(int id) async {
    await _ensureLoggedIn();
    final response = await dio.get('/orders/$id');
    return OrderModel.fromJson(_extractMap(response.data));
  }

  /// 🔹 Confirm pickup (mark order as completed)
  Future<void> confirmPickup(int orderId) async {
    await _ensureLoggedIn();
    await dio.put('/orders/$orderId/complete');
  }
}
