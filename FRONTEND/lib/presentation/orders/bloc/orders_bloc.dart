import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import '../../../repos/orders_repository.dart';
import 'orders_event.dart';
import 'orders_state.dart';

class OrdersBloc extends Bloc<OrdersEvent, OrdersState> {
  final OrdersRepository repo;

  OrdersBloc({OrdersRepository? repo})
    : repo = repo ?? const OrdersRepository(),
      super(const OrdersState(loading: true)) {
    on<OrdersStarted>(_load);
    on<OrdersRefreshed>(_refresh);
    on<OrderPickupConfirmed>(_onPickupConfirmed);
    on<OrderStatusPatched>(_onStatusPatched);
  }

  /// 🔹 Load user's orders on start
  Future<void> _load(OrdersEvent e, Emitter<OrdersState> emit) async {
    emit(state.copyWith(loading: true, error: null));
    try {
      final orders = await repo.getUserOrders();
      emit(state.copyWith(loading: false, orders: orders));
    } catch (err) {
      debugPrint('❌ Orders load error: $err');
      // Never show raw exception text (stack traces, URLs) to the user.
      emit(
        state.copyWith(
          loading: false,
          error: LocaleCubit.l10n.ordersLoadError(friendlyError(err)),
        ),
      );
    }
  }

  /// 🔁 Manual refresh
  Future<void> _refresh(OrdersRefreshed e, Emitter<OrdersState> emit) async {
    try {
      final orders = await repo.getUserOrders();
      emit(state.copyWith(orders: orders, error: null));
    } catch (err) {
      debugPrint('❌ Orders refresh error: $err');
      emit(
        state.copyWith(
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.ordersRefreshError,
          ),
        ),
      );
    }
  }

  /// 🧾 User confirms pickup (ready → completed)
  Future<void> _onPickupConfirmed(
    OrderPickupConfirmed e,
    Emitter<OrdersState> emit,
  ) async {
    final previous = state.orders;
    final updated = state.orders.map((o) {
      if (o.id == e.orderId) {
        return o.copyWith(status: 'completed');
      }
      return o;
    }).toList();

    emit(state.copyWith(orders: updated));

    try {
      await repo.confirmPickup(e.orderId);
    } catch (err) {
      debugPrint('❌ Confirm pickup error: $err');
      // Roll back the optimistic update so the UI matches the server.
      emit(
        state.copyWith(
          orders: previous,
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.pickupConfirmFailed,
          ),
        ),
      );
    }
  }

  /// ⚡ Realtime / external status update (optional)
  void _onStatusPatched(OrderStatusPatched e, Emitter<OrdersState> emit) {
    final updated = state.orders.map((o) {
      if (o.id == e.orderId) {
        return o.copyWith(status: e.status);
      }
      return o;
    }).toList();

    emit(state.copyWith(orders: updated));
  }
}
