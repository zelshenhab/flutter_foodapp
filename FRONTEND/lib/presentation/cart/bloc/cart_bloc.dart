// lib/presentation/cart/bloc/cart_bloc.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';

import '../../../repos/cart_repository.dart';
import '../../../repos/loyalty_repository.dart';
import '../../menu/models/menu_item.dart';
import '../models/cart_item.dart';
import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  final CartRepository repo;
  final LoyaltyRepository loyaltyRepo;

  CartBloc({CartRepository? repo, LoyaltyRepository? loyaltyRepo})
    : repo = repo ?? const CartRepository(),
      loyaltyRepo = loyaltyRepo ?? const LoyaltyRepository(),
      super(const CartState()) {
    on<CartStarted>(_load);
    on<CartRefreshed>(_load);
    on<CartItemAdded>(_addItem);
    on<CartItemRemoved>(_removeItem);
    on<CartItemQtyIncreased>(_increaseQty);
    on<CartItemQtyDecreased>(_decreaseQty);
    on<CartPromoApplied>(_applyPromo);
    on<CartPointsApplied>(_applyPoints);
    on<CartPointsRemoved>(_removePoints);
    on<CartPaymentMethodChanged>(_changeMethod);
    on<CartCleared>(_clear);
  }

  List<CartItem> _mapApiItemsToCartItems(List<dynamic> apiItems) {
    return apiItems.map<CartItem>((raw) {
      final m = Map<String, dynamic>.from(raw as Map);

      final idStr = (m['id'] ?? m['menuItemId'] ?? m['title'] ?? '').toString();

      final menu = MenuItemModel(
        id: idStr,
        serverId: (m['menuItemId'] as num?)?.toInt(),
        name: (m['title'] ?? m['name'] ?? LocaleCubit.l10n.productFallback)
            .toString(),
        price: ((m['unitPrice'] ?? m['price'] ?? 0) as num).toDouble(),
        image:
            (m['image'] as String?) ?? 'assets/images/Chicken-Shawarma-8.jpg',
        categoryId: (m['categoryId']?.toString()) ?? '',
        description: (m['description'] as String?),
      );

      final qty = (m['quantity'] as num? ?? 1).toInt();

      return CartItem(item: menu, qty: qty);
    }).toList();
  }

  Future<void> _load(CartEvent e, Emitter<CartState> emit) async {
    debugPrint("LOAD CART EVENT");
    // Guests have no server cart — don't call the API (it would 401 and show
    // a "failed to load cart" toast on every app start).
    if (!await AuthSession.isLoggedIn()) {
      emit(CartState(paymentMethod: state.paymentMethod));
      return;
    }

    emit(state.copyWith(loading: true, error: null, promoError: null));

    try {
      final data = await repo.getCart();
      final items = _mapApiItemsToCartItems(List.from(data['items'] as List));

      emit(
        state.copyWith(
          loading: false,
          items: items,
          subtotal: (data['subtotal'] as num).toDouble(),
          discount: (data['discount'] as num).toDouble(),
          pointsDiscount: (data['pointsDiscount'] as num?)?.toDouble() ?? 0,
          deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0,
          total: (data['total'] as num?)?.toDouble() ?? 0,
          promoCode: data['promoCode'] as String?,
          promoError: data['promoError'] as String?,
          appliedPoints: data['appliedPoints'] as int?,
          availablePoints: data['availablePoints'] as int?,
          error: null,
        ),
      );
    } catch (e) {
      debugPrint('Error loading cart: $e');
      if (errorStatusCode(e) == 401) {
        // Session ended; the API client already redirects to login.
        emit(state.copyWith(loading: false));
        return;
      }
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(e, fallback: LocaleCubit.l10n.cartLoadFailed),
        ),
      );
    }
  }

  Future<void> _addItem(CartItemAdded e, Emitter<CartState> emit) async {
    final updatedItems = List<CartItem>.from(state.items);
    final index = updatedItems.indexWhere(
      (it) => it.item.serverId == e.item.serverId,
    );

    if (index != -1) {
      final existing = updatedItems[index];
      updatedItems[index] = existing.copyWith(qty: existing.qty + e.quantity);
    } else {
      updatedItems.add(CartItem(item: e.item, qty: e.quantity));
    }

    emit(_recalculateTotals(updatedItems));

    try {
      final serverId = e.item.serverId;
      if (serverId == null) throw StateError('Menu item has no server id');
      await repo.addItem(itemId: serverId, quantity: e.quantity);
      add(CartRefreshed());
    } catch (err) {
      debugPrint('❌ Cart update failed: $err');
      emit(
        state.copyWith(
          error: friendlyError(err, fallback: LocaleCubit.l10n.addItemFailed),
        ),
      );
      // Optimistic change failed → reload the real cart from the server.
      add(CartRefreshed());
    }
  }

  Future<void> _removeItem(CartItemRemoved e, Emitter<CartState> emit) async {
    final updatedItems = List<CartItem>.from(state.items);
    final index = updatedItems.indexWhere((it) => it.item.id == e.itemId);

    if (index == -1) return;

    final item = updatedItems[index];
    updatedItems.removeAt(index);

    emit(_recalculateTotals(updatedItems));

    try {
      await repo.removeItem(itemId: item.item.serverId!);
      add(CartRefreshed());
    } catch (err) {
      debugPrint('❌ Cart update failed: $err');
      emit(
        state.copyWith(
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.removeItemFailed,
          ),
        ),
      );
      // Optimistic change failed → reload the real cart from the server.
      add(CartRefreshed());
    }
  }

  CartState _recalculateTotals(List<CartItem> items) {
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + (item.item.price * item.qty),
    );

    return state.copyWith(
      items: items,
      subtotal: subtotal,
      total:
          subtotal - state.discount - state.pointsDiscount + state.deliveryFee,
    );
  }

  Future<void> _increaseQty(
    CartItemQtyIncreased e,
    Emitter<CartState> emit,
  ) async {
    final updatedItems = List<CartItem>.from(state.items);
    final index = updatedItems.indexWhere((it) => it.item.id == e.itemId);

    if (index == -1) return;

    final item = updatedItems[index];
    final newQty = item.qty + 1;
    updatedItems[index] = item.copyWith(qty: newQty);

    emit(_recalculateTotals(updatedItems));

    try {
      await repo.updateQuantity(itemId: item.item.serverId!, quantity: newQty);
      add(CartRefreshed());
    } catch (err) {
      debugPrint('❌ Cart update failed: $err');
      emit(
        state.copyWith(
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.qtyIncreaseFailed,
          ),
        ),
      );
      // Optimistic change failed → reload the real cart from the server.
      add(CartRefreshed());
    }
  }

  Future<void> _decreaseQty(
    CartItemQtyDecreased e,
    Emitter<CartState> emit,
  ) async {
    final updatedItems = List<CartItem>.from(state.items);
    final index = updatedItems.indexWhere((it) => it.item.id == e.itemId);

    if (index == -1) return;

    final item = updatedItems[index];
    final newQty = item.qty - 1;

    if (newQty <= 0) {
      updatedItems.removeAt(index);
    } else {
      updatedItems[index] = item.copyWith(qty: newQty);
    }

    emit(_recalculateTotals(updatedItems));

    try {
      await repo.updateQuantity(itemId: item.item.serverId!, quantity: newQty);
      add(CartRefreshed());
    } catch (err) {
      debugPrint('❌ Cart update failed: $err');
      emit(
        state.copyWith(
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.qtyDecreaseFailed,
          ),
        ),
      );
      // Optimistic change failed → reload the real cart from the server.
      add(CartRefreshed());
    }
  }

  Future<void> _applyPromo(CartPromoApplied e, Emitter<CartState> emit) async {
    emit(state.copyWith(promoApplying: true, promoError: null));

    try {
      final data = await repo.applyPromo(e.code);

      emit(
        state.copyWith(
          promoApplying: false,
          items: _mapApiItemsToCartItems(List.from(data['items'] as List)),
          subtotal: (data['subtotal'] as num).toDouble(),
          discount: (data['discount'] as num).toDouble(),
          pointsDiscount:
              (data['pointsDiscount'] as num?)?.toDouble() ??
              state.pointsDiscount,
          deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0,
          total: (data['total'] as num?)?.toDouble() ?? 0,
          promoCode: data['promoCode'] as String?,
          promoError: data['promoError'] as String?,
          appliedPoints: data['appliedPoints'] as int?,
          availablePoints: data['availablePoints'] as int?,
        ),
      );
    } catch (e) {
      // Only a 4xx means the code itself is bad; network/server problems get
      // their own message instead of "invalid promo".
      final status = errorStatusCode(e);
      final isBadCode = status != null && status >= 400 && status < 500;
      final msg = isBadCode
          ? LocaleCubit.l10n.invalidPromo
          : friendlyError(e, fallback: LocaleCubit.l10n.invalidPromo);
      emit(state.copyWith(promoApplying: false, promoError: msg, error: msg));
    }
  }

  // ✅ ADD LOYALTY POINTS HANDLERS
  Future<void> _applyPoints(
    CartPointsApplied e,
    Emitter<CartState> emit,
  ) async {
    emit(state.copyWith(loading: true));

    try {
      final data = await repo.applyPoints(e.points);

      emit(
        state.copyWith(
          loading: false,
          items: _mapApiItemsToCartItems(List.from(data['items'] as List)),
          subtotal: (data['subtotal'] as num).toDouble(),
          discount: (data['discount'] as num).toDouble(),
          pointsDiscount: (data['pointsDiscount'] as num?)?.toDouble() ?? 0,
          deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0,
          total: (data['total'] as num?)?.toDouble() ?? 0,
          promoCode: data['promoCode'] as String?,
          appliedPoints: data['appliedPoints'] as int?,
          availablePoints: data['availablePoints'] as int?,
          error: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(
            e,
            fallback: LocaleCubit.l10n.applyBonusesFailed,
          ),
        ),
      );
    }
  }

  Future<void> _removePoints(
    CartPointsRemoved e,
    Emitter<CartState> emit,
  ) async {
    emit(state.copyWith(loading: true));

    try {
      final data = await repo.removePoints();

      emit(
        state.copyWith(
          loading: false,
          items: _mapApiItemsToCartItems(List.from(data['items'] as List)),
          subtotal: (data['subtotal'] as num).toDouble(),
          discount: (data['discount'] as num).toDouble(),
          pointsDiscount: 0,
          deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0,
          total: (data['total'] as num?)?.toDouble() ?? 0,
          promoCode: data['promoCode'] as String?,
          appliedPoints: 0,
          availablePoints: data['availablePoints'] as int?,
          error: null,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(
            e,
            fallback: LocaleCubit.l10n.cancelBonusesFailed,
          ),
        ),
      );
    }
  }

  void _changeMethod(CartPaymentMethodChanged e, Emitter<CartState> emit) {
    emit(state.copyWith(paymentMethod: e.method));
  }

  Future<void> _clear(CartCleared e, Emitter<CartState> emit) async {
    emit(const CartState());
  }
}
