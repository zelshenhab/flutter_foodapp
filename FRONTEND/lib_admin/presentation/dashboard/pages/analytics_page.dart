import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

import '../bloc/analytics_bloc.dart';
import '../bloc/analytics_event.dart';
import '../bloc/analytics_state.dart';

const _statusMeta = <String, (String, Color)>{
  'pending': ('Новые', AppColors.textMuted),
  'preparing': ('Готовятся', Color(0xFFFFB74D)),
  'ready': ('Готовы к выдаче', AppColors.accent),
  'delivering': ('В пути', Color(0xFFFFB74D)),
  'completed': ('Выполнены', AppColors.success),
  'cancelled': ('Отменены', AppColors.error),
};

String _periodLabel(AnalyticsPeriod p) => switch (p) {
  AnalyticsPeriod.today => 'Сегодня',
  AnalyticsPeriod.week => '7 дней',
  AnalyticsPeriod.month => '30 дней',
  AnalyticsPeriod.all => 'Всё время',
};

num _num(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<AnalyticsBloc>();
    bloc.add(const AnalyticsLoad());
    // Quiet background refresh every 30s (keeps data on screen, no flicker).
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      bloc.add(const AnalyticsLoad(silent: true));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AnalyticsBloc, AnalyticsState>(
      builder: (context, state) {
        final bloc = context.read<AnalyticsBloc>();

        if (state.loading && !state.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.error != null && !state.hasData) {
          return _ErrorView(
            message: state.error!,
            onRetry: () => bloc.add(const AnalyticsLoad()),
          );
        }

        return LayoutBuilder(
          builder: (context, c) {
            final wide = c.maxWidth >= 1000;
            final kpiCols = c.maxWidth >= 1000
                ? 4
                : (c.maxWidth >= 560 ? 2 : 1);

            final revenue = _Panel(
              title: 'Выручка по дням',
              child: _RevenueChart(points: state.dailyRevenue),
            );
            final statuses = _Panel(
              title: 'Заказы по статусам',
              child: _StatusBreakdown(data: state.ordersByStatus),
            );
            final top = _Panel(
              title: 'Топ продаж',
              child: _TopItems(items: state.bestSelling),
            );

            return RefreshIndicator(
              onRefresh: () async => bloc.add(const AnalyticsLoad()),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _Header(
                    state: state,
                    onPeriod: (p) => bloc.add(AnalyticsLoad(period: p)),
                    onRefresh: () => bloc.add(const AnalyticsLoad()),
                  ),
                  if (state.error != null) ...[
                    const SizedBox(height: 12),
                    _InlineError(message: state.error!),
                  ],
                  const SizedBox(height: 16),
                  _KpiGrid(summary: state.summary, columns: kpiCols),
                  const SizedBox(height: 16),
                  if (wide)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(flex: 3, child: revenue),
                          const SizedBox(width: 16),
                          Expanded(flex: 2, child: statuses),
                        ],
                      ),
                    )
                  else ...[
                    revenue,
                    const SizedBox(height: 16),
                    statuses,
                  ],
                  const SizedBox(height: 16),
                  top,
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ───────────────────────── header ─────────────────────────

class _Header extends StatelessWidget {
  final AnalyticsState state;
  final ValueChanged<AnalyticsPeriod> onPeriod;
  final VoidCallback onRefresh;

  const _Header({
    required this.state,
    required this.onPeriod,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final updated = state.lastUpdated;
    final updatedText = updated == null
        ? ''
        : 'Обновлено в ${updated.hour.toString().padLeft(2, '0')}:'
              '${updated.minute.toString().padLeft(2, '0')}';

    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Обзор',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              updatedText,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Scrolls sideways on narrow screens instead of overflowing.
            Flexible(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<AnalyticsPeriod>(
                  showSelectedIcon: false,
                  segments: [
                    for (final p in AnalyticsPeriod.values)
                      ButtonSegment(value: p, label: Text(_periodLabel(p))),
                  ],
                  selected: {state.period},
                  onSelectionChanged: (s) => onPeriod(s.first),
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected)
                          ? AppColors.accent.withValues(alpha: 0.18)
                          : AppColors.card,
                    ),
                    foregroundColor: WidgetStateProperty.resolveWith(
                      (s) => s.contains(WidgetState.selected)
                          ? AppColors.accent
                          : AppColors.text,
                    ),
                    side: WidgetStateProperty.all(
                      const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 40,
              height: 40,
              child: state.refreshing
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      tooltip: 'Обновить',
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── KPI ─────────────────────────

class _KpiGrid extends StatelessWidget {
  final Map<String, dynamic> summary;
  final int columns;

  const _KpiGrid({required this.summary, required this.columns});

  @override
  Widget build(BuildContext context) {
    final cards = [
      _Kpi(
        label: 'Выручка',
        value: _num(summary['totalRevenue']).toDouble(),
        format: money,
        icon: Icons.payments_outlined,
      ),
      _Kpi(
        label: 'Заказы',
        value: _num(summary['totalOrders']).toDouble(),
        format: (v) => v.round().toString(),
        icon: Icons.receipt_long_outlined,
      ),
      _Kpi(
        label: 'Средний чек',
        value: _num(summary['avgOrderValue']).toDouble(),
        format: money,
        icon: Icons.trending_up_rounded,
      ),
      _Kpi(
        label: 'Покупатели',
        value: _num(summary['activeUsers']).toDouble(),
        format: (v) => v.round().toString(),
        icon: Icons.people_outline_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, c) {
        const gap = 16.0;
        final w = (c.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [for (final k in cards) SizedBox(width: w, child: k)],
        );
      },
    );
  }
}

class _Kpi extends StatelessWidget {
  final String label;
  final double value;
  final String Function(double) format;
  final IconData icon;

  const _Kpi({
    required this.label,
    required this.value,
    required this.format,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                // Count-up whenever the number changes.
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: value),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      format(v),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── panels ─────────────────────────

class _Panel extends StatelessWidget {
  final String title;
  final Widget child;

  const _Panel({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 120,
    child: Center(
      child: Text(
        'Нет данных за этот период',
        style: TextStyle(color: AppColors.textMuted),
      ),
    ),
  );
}

/// Simple animated bar chart (no extra package). Shows the last 14 days
/// that have data; hover/tap a bar for the exact value.
class _RevenueChart extends StatelessWidget {
  final List<dynamic> points;

  const _RevenueChart({required this.points});

  @override
  Widget build(BuildContext context) {
    final data = points
        .whereType<Map>()
        .map((m) => (date: '${m['date']}', total: _num(m['total']).toDouble()))
        .toList();
    final shown = data.length > 14 ? data.sublist(data.length - 14) : data;
    if (shown.isEmpty) return const _Empty();

    final maxV = shown.map((e) => e.total).fold<double>(0, math.max);

    return SizedBox(
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, p) in shown.indexed)
            Expanded(
              child: Tooltip(
                message: '${_shortDate(p.date)} — ${money(p.total)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              begin: 0,
                              end: maxV == 0 ? 0 : p.total / maxV,
                            ),
                            duration: Duration(milliseconds: 500 + i * 40),
                            curve: Curves.easeOutCubic,
                            builder: (_, f, __) => FractionallySizedBox(
                              heightFactor: math.max(f, 0.02),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: i == shown.length - 1
                                      ? AppColors.accent
                                      : AppColors.accent.withValues(
                                          alpha: 0.45,
                                        ),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _shortDate(p.date),
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _shortDate(String iso) {
    final d = DateTime.tryParse(iso);
    if (d == null) return iso;
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
  }
}

class _StatusBreakdown extends StatelessWidget {
  final Map<String, dynamic> data;

  const _StatusBreakdown({required this.data});

  @override
  Widget build(BuildContext context) {
    final entries = _statusMeta.entries
        .map(
          (e) => (
            key: e.key,
            label: e.value.$1,
            color: e.value.$2,
            count: _num(data[e.key]).toInt(),
          ),
        )
        .where((e) => e.count > 0 || e.key != 'delivering')
        .toList();
    final total = entries.fold<int>(0, (s, e) => s + e.count);
    if (total == 0) return const _Empty();

    return Column(
      children: [
        for (final e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: e.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.label)),
                    Text(
                      '${e.count}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: e.count / total),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      color: e.color,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TopItems extends StatelessWidget {
  final List<dynamic> items;

  const _TopItems({required this.items});

  @override
  Widget build(BuildContext context) {
    final list = items.whereType<Map>().take(5).toList();
    if (list.isEmpty) return const _Empty();
    final maxQty = list
        .map((m) => _num(m['qty']).toDouble())
        .fold<double>(0, math.max);

    return Column(
      children: [
        for (final (i, m) in list.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == 0
                        ? AppColors.accent
                        : AppColors.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: i == 0 ? Colors.white : AppColors.accent,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: Text(
                    '${m['title'] ?? '—'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        begin: 0,
                        end: maxQty == 0 ? 0 : _num(m['qty']) / maxQty,
                      ),
                      duration: Duration(milliseconds: 500 + i * 80),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        color: AppColors.accent,
                        backgroundColor: AppColors.border,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 120,
                  child: Text(
                    '${_num(m['qty']).toInt()} шт · ${money(_num(m['total']))}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ───────────────────────── errors ─────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 40, color: AppColors.error),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Повторить'),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  const _InlineError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$message Показаны последние загруженные данные.',
              style: const TextStyle(color: AppColors.text, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
