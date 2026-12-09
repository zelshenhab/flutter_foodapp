import '../admin_api_client.dart';

class AnalyticsRepo {
  final AdminApiClient api;

  AnalyticsRepo(this.api);

  String _buildQuery(DateTime? from, DateTime? to) {
    if (from == null && to == null) return "";
    final params = <String, String>{
      if (from != null) 'from': from.toIso8601String(),
      if (to != null) 'to': to.toIso8601String(),
    };
    return '?${Uri(queryParameters: params).query}';
  }

  Future<List<dynamic>> dailyRevenue({DateTime? from, DateTime? to}) async {
    final res = await api.get(
      "/analytics/daily-revenue${_buildQuery(from, to)}",
    );
    return res["data"];
  }

  Future<Map<String, dynamic>> ordersByStatus({
    DateTime? from,
    DateTime? to,
  }) async {
    final res = await api.get(
      "/analytics/orders-by-status${_buildQuery(from, to)}",
    );
    return Map<String, dynamic>.from(res["data"] as Map);
  }

  Future<List<dynamic>> bestSelling({DateTime? from, DateTime? to}) async {
    final res = await api.get(
      "/analytics/best-selling-items${_buildQuery(from, to)}",
    );
    return res["data"];
  }

Future<Map<String, dynamic>> summary({
  DateTime? from,
  DateTime? to,
}) async {
  final res = await api.get(
    "/analytics/dashboard-stats${_buildQuery(from, to)}",
  );

  return Map<String, dynamic>.from(res["data"] as Map);
}
}