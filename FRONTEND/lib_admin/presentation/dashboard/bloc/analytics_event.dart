import 'package:equatable/equatable.dart';

/// Dashboard period.
enum AnalyticsPeriod { today, week, month, all }

abstract class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();
  @override
  List<Object?> get props => [];
}

/// Load (or reload) the dashboard.
/// [period] null = keep the current one. [silent] = background auto-refresh:
/// keep showing the current data, no full-screen loading.
class AnalyticsLoad extends AnalyticsEvent {
  final AnalyticsPeriod? period;
  final bool silent;
  const AnalyticsLoad({this.period, this.silent = false});

  @override
  List<Object?> get props => [period, silent];
}
