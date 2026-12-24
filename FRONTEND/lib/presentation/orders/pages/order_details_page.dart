import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../widgets/order_again_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/services/notification_service.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import '../../../repos/orders_repository.dart';
import '../bloc/orders_bloc.dart';
import '../bloc/orders_event.dart';
import '../models/order_model.dart';
import '../widgets/order_card.dart' show OrderStatusChip;
import '../widgets/order_item_row.dart';
import 'package:flutter_foodapp/core/utils/date_format.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import '../../common/widgets/gold_refresh.dart';

class OrderDetailsPage extends StatefulWidget {
  final OrderModel order;

  const OrderDetailsPage({super.key, required this.order});

  @override
  State<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {
  final OrdersRepository _repo = const OrdersRepository();

  OrderModel? fullOrder;
  bool loading = true;
  String? _lastStatus;
  Timer? _pollTimer;
  bool _polling = false;

  @override
  void initState() {
    super.initState();
    _lastStatus = widget.order.status;
    _loadOrder(initial: true);
    _startPollingIfNeeded(widget.order.status);
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  bool _isLiveStatus(String status) =>
      status == 'pending' || status == 'preparing' || status == 'ready';

  void _startPollingIfNeeded(String status) {
    if (!_isLiveStatus(status)) {
      _pollTimer?.cancel();
      _pollTimer = null;
      return;
    }
    if (_pollTimer != null && _pollTimer!.isActive) return;

    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      _loadOrder(silent: true);
    });
  }

  Future<void> _loadOrder({bool initial = false, bool silent = false}) async {
    if (_polling) return;
    _polling = true;

    try {
      final result = await _repo.getOrderDetail(widget.order.id);
      if (!mounted) return;

      final previous = _lastStatus ?? fullOrder?.status ?? widget.order.status;
      _lastStatus = result.status;

      setState(() {
        fullOrder = result;
        if (initial || !silent) loading = false;
      });

      _maybeNotifyReady(
        previous: previous,
        next: result.status,
        orderId: result.id,
      );
      _patchParentBloc(result);
      _startPollingIfNeeded(result.status);
    } catch (e) {
      debugPrint('❌ OrderDetails error: $e');
      if (!mounted) return;
      if (initial) {
        setState(() => loading = false);
        // We still show the summary we already have, but tell the user the
        // details could not be refreshed.
        AppToast.error(
          context,
          friendlyError(e, fallback: context.l10n.orderLoadFailed),
        );
      } else if (!silent) {
        AppToast.error(context, friendlyError(e));
      }
    } finally {
      _polling = false;
    }
  }

  Future<void> _maybeNotifyReady({
    required String previous,
    required String next,
    required int orderId,
  }) async {
    if (previous == 'ready' || next != 'ready') return;
    if (!mounted) return;
    final l10n = context.l10n;
    await NotificationService.notifyOrderReadyOnce(
      orderId: orderId,
      title: l10n.orderReadyTitle,
      body: l10n.orderReadyBody(orderId),
    );
  }

  void _patchParentBloc(OrderModel order) {
    try {
      context.read<OrdersBloc>().add(
        OrderStatusPatched(order.id, order.status),
      );
    } catch (_) {
      // Details can be opened without a parent OrdersBloc.
    }
  }

  Future<void> _confirmPickup(OrderModel order) async {
    final l10n = context.l10n;

    try {
      await _repo.confirmPickup(order.id);
    } catch (e) {
      debugPrint('❌ Confirm pickup error: $e');
      if (!mounted) return;
      AppToast.error(
        context,
        friendlyError(e, fallback: l10n.pickupConfirmFailed),
      );
      return;
    }

    if (!mounted) return;
    _patchParentBloc(order.copyWith(status: 'completed'));
    AppToast.success(context, l10n.enjoyMeal);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final order = fullOrder ?? widget.order;

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      // Any order can be put back in the cart with one tap (shown for active
      // ones too: many restaurants never move orders past "pending").
      bottomNavigationBar: order.items.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: OrderAgainButton(order: order),
            ),
      appBar: AppBar(
        title: Text(l10n.orderNumber(order.id)),
        leading: Navigator.canPop(context) ? const BackButton() : null,
      ),
      body: SafeArea(
        child: GoldRefresh(
          onRefresh: () => _loadOrder(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.brandPickup,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatDateTime(order.createdAt),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    OrderStatusChip(status: order.status),
                  ],
                ),
              ),
              if (order.addressText.isNotEmpty) ...[
                const Divider(color: AppColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.pickupLocation,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              order.addressText,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const Divider(color: AppColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(
                  l10n.orderComposition,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (order.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.noItemsInOrder,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    children: order.items
                        .map(
                          (i) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: OrderItemRow(item: i),
                          ),
                        )
                        .toList(),
                  ),
                ),
              const Divider(color: AppColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    _row(l10n.orderSum, money(order.subtotal)),
                    if (order.deliveryFee > 0)
                      _row(l10n.serviceFee, money(order.deliveryFee)),
                    if (order.discount > 0)
                      _row(l10n.discount, money(order.discount, sign: '−')),
                    const Divider(color: AppColors.border),
                    _row(l10n.total, money(order.total), bold: true),
                  ],
                ),
              ),
              if (order.status == 'ready')
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check_circle_outline),
                      label: Text(l10n.confirmPickup),
                      onPressed: () => _confirmPickup(order),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
