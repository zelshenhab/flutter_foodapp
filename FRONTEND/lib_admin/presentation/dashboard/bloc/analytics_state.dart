import 'package:equatable/equatable.dart';

import 'analytics_event.dart';

class AnalyticsState extends Equatable {
  final bool loading;
  final bool refreshing;
  final String? error;
  final AnalyticsPeriod period;
  final DateTime? lastUpdated;

  final List<dynamic> dailyRevenue;
  final Map<String, dynamic> ordersByStatus;
  final List<dynamic> bestSelling;
  final Map<String, dynamic> summary;

  const AnalyticsState({
    this.loading = false,
    this.refreshing = false,
    this.error,
    this.period = AnalyticsPeriod.today,
    this.lastUpdated,
    this.dailyRevenue = const [],
    this.ordersByStatus = const {},
    this.bestSelling = const [],
    this.summary = const {},
  });

  bool get hasData => lastUpdated != null;

  AnalyticsState copyWith({
    bool? loading,
    bool? refreshing,
    String? error,
    AnalyticsPeriod? period,
    DateTime? lastUpdated,
    List<dynamic>? dailyRevenue,
    Map<String, dynamic>? ordersByStatus,
    List<dynamic>? bestSelling,
    Map<String, dynamic>? summary,
  }) {
    return AnalyticsState(
      loading: loading ?? this.loading,
      refreshing: refreshing ?? this.refreshing,
      error: error,
      period: period ?? this.period,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      dailyRevenue: dailyRevenue ?? this.dailyRevenue,
      ordersByStatus: ordersByStatus ?? this.ordersByStatus,
      bestSelling: bestSelling ?? this.bestSelling,
      summary: summary ?? this.summary,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        refreshing,
        error,
        period,
        lastUpdated,
        dailyRevenue,
        ordersByStatus,
        bestSelling,
        summary,
      ];
}
