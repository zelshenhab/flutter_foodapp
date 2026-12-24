import 'dart:async';

import 'package:material_ui/material_ui.dart';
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
    on<_CartFlushed>(_flush);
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
        // No photo → "" (AppImage shows the placeholder).
        image: (m['image'] as String?) ?? '',
        categoryId: (m['categoryId']?.toString()) ?? '',
        description: (m['description'] as String?),
      );

      final qty = (m['quantity'] as num? ?? 1).toInt();

      return CartItem(item: menu, qty: qty);
    }).toList();
  }

  // ================= SERVER SYNC =================

  /// Quantity of each dish (by server id) the server is known to hold.
  final Map<int, int> _serverQty = {};

  /// Dishes changed on screen but not sent yet.
  final Set<int> _dirty = {};
  Timer? _flushTimer;
  bool _flushing = false;
  Future<void>? _loadInFlight;

  /// Taps within this window are sent as one request (the final quantity).
  static const flushDelay = Duration(milliseconds: 400);

  bool get _hasPendingWrites =>
      _dirty.isNotEmpty || _flushing || (_flushTimer?.isActive ?? false);

  List<CartItem> _serverItems(Map<String, dynamic> data) {
    final items = _mapApiItemsToCartItems(List.from(data['items'] as List));
    _rememberServer(items);
    return items;
  }

  void _rememberServer(List<CartItem> items) {
    _serverQty
      ..clear()
      ..addEntries(
        items
            .where((i) => i.item.serverId != null)
            .map((i) => MapEntry(i.item.serverId!, i.qty)),
      );
  }

  /// The whole cart as the server sent it.
  CartState _fromServer(Map<String, dynamic> data) {
    final items = _serverItems(data);
    return state.copyWith(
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
    );
  }

  Future<void> _load(CartEvent e, Emitter<CartState> emit) {
    // App start and the cart tab ask at the same moment → one request.
    return _loadInFlight ??= _doLoad(
      emit,
    ).whenComplete(() => _loadInFlight = null);
  }

  Future<void> _doLoad(Emitter<CartState> emit) async {
    // Guests have no server cart — don't call the API (it would 401 and show
    // a "failed to load cart" toast on every app start).
    if (!await AuthSession.isLoggedIn()) {
      _serverQty.clear();
      emit(CartState(paymentMethod: state.paymentMethod));
      return;
    }

    emit(state.copyWith(loading: true, error: null, promoError: null));

    try {
      final data = await repo.getCart();
      // The customer is still tapping: their numbers win, the sync after
      // the last tap brings the server's totals.
      if (_hasPendingWrites) {
        emit(state.copyWith(loading: false));
        return;
      }
      emit(_fromServer(data));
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

  /// Shows the new quantity right away and sends it a moment later.
  void _setQty(MenuItemModel item, int qty, Emitter<CartState> emit) {
    final serverId = item.serverId;
    final items = List<CartItem>.from(state.items);
    final i = serverId == null
        ? items.indexWhere((it) => it.item.id == item.id)
        : items.indexWhere((it) => it.item.serverId == serverId);
    if (qty <= 0) {
      if (i != -1) items.removeAt(i);
    } else if (i != -1) {
      items[i] = items[i].copyWith(qty: qty);
    } else {
      items.add(CartItem(item: item, qty: qty));
    }
    emit(_recalculateTotals(items));

    if (serverId == null) {
      emit(state.copyWith(error: LocaleCubit.l10n.addItemFailed));
      add(const CartRefreshed());
      return;
    }
    _dirty.add(serverId);
    _flushTimer?.cancel();
    _flushTimer = Timer(flushDelay, () {
      if (!isClosed) add(const _CartFlushed());
    });
  }

  int _qtyOf(int serverId) => state.items
      .where((it) => it.item.serverId == serverId)
      .fold(0, (s, it) => s + it.qty);

  Future<void> _flush(_CartFlushed e, Emitter<CartState> emit) async {
    if (_flushing) return; // the running flush picks the new changes up
    _flushing = true;
    Map<String, dynamic>? last;
    var sent = false;
    try {
      while (_dirty.isNotEmpty) {
        final id = _dirty.first;
        _dirty.remove(id);
        final want = _qtyOf(id);
        final had = _serverQty[id] ?? 0;
        if (want == had) continue;
        sent = true;
        last = had == 0
            ? await repo.addItem(itemId: id, quantity: want)
            : await repo.updateQuantity(itemId: id, quantity: want);
        _serverQty[id] = want;
      }
      _flushing = false;
      if (_hasPendingWrites || !sent) return;
      // The server's reply already has the new cart (totals, discounts):
      // no extra request. Older servers answer without it → fetch once.
      if (last != null) {
        emit(_fromServer(last));
      } else {
        add(const CartRefreshed());
      }
    } catch (err) {
      debugPrint('Cart update failed: $err');
      _dirty.clear();
      _flushing = false;
      emit(
        state.copyWith(
          error: friendlyError(err, fallback: LocaleCubit.l10n.addItemFailed),
        ),
      );
      // Optimistic change failed → reload the real cart from the server.
      add(const CartRefreshed());
    } finally {
      _flushing = false;
      if (_dirty.isNotEmpty && !(_flushTimer?.isActive ?? false)) {
        add(const _CartFlushed());
      }
    }
  }

  @override
  Future<void> close() {
    _flushTimer?.cancel();
    return super.close();
  }

  void _addItem(CartItemAdded e, Emitter<CartState> emit) {
    final current = e.item.serverId == null ? 0 : _qtyOf(e.item.serverId!);
    _setQty(e.item, current + e.quantity, emit);
  }

  CartItem? _find(String id) {
    for (final it in state.items) {
      if (it.item.id == id) return it;
    }
    return null;
  }

  void _removeItem(CartItemRemoved e, Emitter<CartState> emit) {
    final it = _find(e.itemId);
    if (it != null) _setQty(it.item, 0, emit);
  }

  void _increaseQty(CartItemQtyIncreased e, Emitter<CartState> emit) {
    final it = _find(e.itemId);
    if (it != null) _setQty(it.item, it.qty + 1, emit);
  }

  void _decreaseQty(CartItemQtyDecreased e, Emitter<CartState> emit) {
    final it = _find(e.itemId);
    if (it != null) _setQty(it.item, it.qty - 1, emit);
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

  Future<void> _applyPromo(CartPromoApplied e, Emitter<CartState> emit) async {
    emit(state.copyWith(promoApplying: true, promoError: null));

    try {
      final data = await repo.applyPromo(e.code);

      emit(
        state.copyWith(
          promoApplying: false,
          items: _serverItems(data),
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
          items: _serverItems(data),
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
          items: _serverItems(data),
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
    _flushTimer?.cancel();
    _dirty.clear();
    _serverQty.clear();
    emit(const CartState());
  }
}

/// Internal: send the quantities changed on screen to the server.
class _CartFlushed extends CartEvent {
  const _CartFlushed();
}
