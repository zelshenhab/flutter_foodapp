import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repos/analytics_repo.dart';
import 'analytics_event.dart';
import 'analytics_state.dart';

class AnalyticsBloc extends Bloc<AnalyticsEvent, AnalyticsState> {
  final AnalyticsRepo repo;

  AnalyticsBloc(this.repo) : super(const AnalyticsState()) {
    on<AnalyticsLoad>(_onLoad);
  }

  /// Start of the period in UTC (backend compares ISO timestamps).
  /// Before, from/to were never sent, so "today" cards showed all-time data.
  static DateTime? fromFor(AnalyticsPeriod p, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    switch (p) {
      case AnalyticsPeriod.today:
        return today.toUtc();
      case AnalyticsPeriod.week:
        return today.subtract(const Duration(days: 6)).toUtc();
      case AnalyticsPeriod.month:
        return today.subtract(const Duration(days: 29)).toUtc();
      case AnalyticsPeriod.all:
        return null;
    }
  }

  Future<void> _onLoad(AnalyticsLoad e, Emitter<AnalyticsState> emit) async {
    final period = e.period ?? state.period;
    final periodChanged = period != state.period;
    final silent = e.silent && state.hasData && !periodChanged;

    // Skip a background refresh if a load is already running.
    if (e.silent && (state.loading || state.refreshing)) return;

    emit(state.copyWith(
      period: period,
      loading: !silent && !state.hasData,
      refreshing: silent || state.hasData,
      error: null,
    ));

    final from = fromFor(period);
    final to = from == null ? null : DateTime.now().toUtc();

    try {
      final results = await Future.wait([
        repo.dailyRevenue(from: from, to: to),
        repo.ordersByStatus(from: from, to: to),
        repo.bestSelling(from: from, to: to),
        repo.summary(from: from, to: to),
      ]);

      emit(state.copyWith(
        loading: false,
        refreshing: false,
        lastUpdated: DateTime.now(),
        dailyRevenue: results[0] as List<dynamic>,
        ordersByStatus: results[1] as Map<String, dynamic>,
        bestSelling: results[2] as List<dynamic>,
        summary: results[3] as Map<String, dynamic>,
      ));
    } catch (err) {
      debugPrint('❌ Analytics load error: $err');
      emit(state.copyWith(
        loading: false,
        refreshing: false,
        error: 'Не удалось загрузить аналитику. Проверьте подключение.',
      ));
    }
  }
}
