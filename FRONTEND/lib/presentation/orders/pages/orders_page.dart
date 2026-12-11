import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/services/notification_service.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import '../../common/widgets/animations.dart';
import '../../common/widgets/app_tabs.dart';
import '../../common/widgets/app_toast.dart';
import '../../common/widgets/status_view.dart';
import '../bloc/orders_bloc.dart';
import '../bloc/orders_event.dart';
import '../bloc/orders_state.dart';
import '../models/order_model.dart';
import '../widgets/order_card.dart';
import 'order_details_page.dart';
import '../../common/widgets/list_skeleton.dart';
import '../../common/widgets/gold_refresh.dart';

class OrdersPage extends StatelessWidget {
  /// For tests: a ready bloc instead of one that loads from the server.
  final OrdersBloc? debugBloc;

  const OrdersPage({super.key, this.debugBloc});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider(
      create: (_) => debugBloc ?? (OrdersBloc()..add(OrdersStarted())),
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.myOrders)),
        body: const _OrdersLiveBody(),
      ),
    );
  }
}

class _OrdersLiveBody extends StatefulWidget {
  const _OrdersLiveBody();

  @override
  State<_OrdersLiveBody> createState() => _OrdersLiveBodyState();
}

class _OrdersLiveBodyState extends State<_OrdersLiveBody> {
  Timer? _pollTimer;
  final Map<int, String> _knownStatuses = {};
  bool _seeded = false;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      final state = context.read<OrdersBloc>().state;
      final hasActive = state.orders.any((o) => o.isActive);
      if (hasActive) {
        context.read<OrdersBloc>().add(OrdersRefreshed());
      }
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _onOrdersUpdated(List<OrderModel> orders) async {
    if (!_seeded) {
      for (final o in orders) {
        _knownStatuses[o.id] = o.status;
      }
      _seeded = true;
      return;
    }

    final l10n = context.l10n;
    for (final order in orders) {
      final prev = _knownStatuses[order.id];
      _knownStatuses[order.id] = order.status;
      if (prev != null && prev != 'ready' && order.status == 'ready') {
        await NotificationService.notifyOrderReadyOnce(
          orderId: order.id,
          title: l10n.orderReadyTitle,
          body: l10n.orderReadyBody(order.id),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    Future<void> refresh() async {
      context.read<OrdersBloc>().add(OrdersRefreshed());
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }

    return BlocConsumer<OrdersBloc, OrdersState>(
      listenWhen: (p, c) => p.orders != c.orders || p.error != c.error,
      listener: (context, state) {
        _onOrdersUpdated(state.orders);
        // List is still visible → show refresh/pickup errors as a toast.
        if (state.error != null && state.orders.isNotEmpty) {
          AppToast.error(context, state.error!);
        }
      },
      builder: (context, state) {
        if (state.loading && state.orders.isEmpty) {
          return const CardListSkeleton();
        }
        if (state.error != null && state.orders.isEmpty) {
          return RefreshableStatus(
            onRefresh: refresh,
            child: StatusView.error(
              message: state.error!,
              actionLabel: l10n.retry,
              onAction: () => context.read<OrdersBloc>().add(OrdersStarted()),
            ),
          );
        }
        if (state.orders.isEmpty) {
          return RefreshableStatus(
            onRefresh: refresh,
            child: const _NoOrdersView(),
          );
        }

        // In progress first, then history, each under its own title.
        final active = state.orders.where((o) => o.isActive).toList();
        final past = state.orders.where((o) => !o.isActive).toList();
        final rows = <Widget>[
          if (active.isNotEmpty)
            _SectionTitle(text: l10n.ordersNow, count: active.length),
          for (final o in active) _card(context, o),
          if (past.isNotEmpty)
            _SectionTitle(text: l10n.ordersHistory, count: past.length),
          for (final o in past) _card(context, o),
        ];

        return GoldRefresh(
          onRefresh: refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            itemCount: rows.length,
            itemBuilder: (context, index) =>
                FadeSlideIn(index: index, child: rows[index]),
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, OrderModel order) {
    return OrderCard(
      key: ValueKey('order-${order.id}'),
      order: order,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<OrdersBloc>(),
              child: OrderDetailsPage(order: order),
            ),
          ),
        ).then((_) {
          if (context.mounted) {
            context.read<OrdersBloc>().add(OrdersRefreshed());
          }
        });
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final int count;
  const _SectionTitle({required this.text, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Row(
        children: [
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: AppColors.accent,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// No orders yet: friendly picture, a line about how it works and a way to
/// the menu.
class _NoOrdersView extends StatelessWidget {
  const _NoOrdersView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: SizedBox(
              width: 130,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.accent.withValues(alpha: 0.10),
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.30),
                      ),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 50,
                      color: AppColors.accent,
                    ),
                  ),
                  PositionedDirectional(
                    end: 4,
                    bottom: 6,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.accent,
                        border: Border.all(
                          color: AppColors.background,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            l10n.noOrdersYet,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.noOrdersSub,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, height: 1.45),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).popUntil((r) => r.isFirst);
              AppTabs.go(0);
            },
            icon: const Icon(Icons.restaurant_menu_rounded),
            label: Text(l10n.browseMenu),
          ),
        ],
      ),
    );
  }
}
