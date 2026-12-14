import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/utils/api_error.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import '../models/category.dart';
import 'menu_event.dart';
import 'menu_state.dart';

import '../../../core/api_client.dart';

class MenuBloc extends Bloc<MenuEvent, MenuState> {
  MenuBloc() : super(const MenuState()) {
    on<MenuStarted>(_onStarted);
    on<MenuCategorySelected>(_onCategorySelected);
    on<MenuRefreshed>(_onRefreshed);
    on<MenuSynced>(_onSynced);
    on<MenuSearchChanged>(_onSearchChanged);
    on<MenuFavoritesChanged>(_onFavoritesChanged);
  }

  List<MenuItemModel> _allItems = const [];
  Set<String> _favorites = const {};

  void _onFavoritesChanged(MenuFavoritesChanged e, Emitter<MenuState> emit) {
    _favorites = e.ids;
    if (state.selectedCategoryId != FavoritesCubit.categoryId) return;
    emit(
      state.copyWith(
        items: _applyFilters(
          categoryId: state.selectedCategoryId,
          query: state.searchQuery,
        ),
      ),
    );
  }

  // ================= START =================

  /// Last menu the server sent, kept on the phone so the next launch shows
  /// it instantly (the fresh copy is then fetched in the background).
  static const cacheKey = 'menu_cache_v1';

  Future<String?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(cacheKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String sig) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(cacheKey, sig);
    } catch (_) {}
  }

  /// Fills the menu from `[categoriesBody, itemsBody]` (the raw server JSON).
  void _applyMenu(Object? cats, Object? items, Emitter<MenuState> emit) {
    final catsList = ((cats as Map)['data'] as List)
        .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _allItems = ((items as Map)['data'] as List)
        .map((e) => MenuItemModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    // Keep the customer's category if it still exists.
    final selected =
        (state.selectedCategoryId == FavoritesCubit.categoryId ||
            catsList.any((c) => c.id == state.selectedCategoryId))
        ? state.selectedCategoryId
        : (catsList.isNotEmpty ? catsList.first.id : null);

    emit(
      MenuState(
        categories: catsList,
        selectedCategoryId: selected,
        items: _applyFilters(categoryId: selected, query: state.searchQuery),
        searchQuery: state.searchQuery,
        allItems: _allItems,
      ),
    );
  }

  Future<void> _onStarted(MenuStarted event, Emitter<MenuState> emit) async {
    var fromCache = false;
    if (state.categories.isEmpty) {
      final cached = await _readCache();
      if (cached != null) {
        try {
          final both = jsonDecode(cached) as List;
          _applyMenu(both[0], both[1], emit);
          fromCache = true;
          _lastSyncSig = cached;
        } catch (_) {
          fromCache = false;
        }
      }
    }
    if (!fromCache) emit(state.copyWith(loading: true, error: null));

    try {
      // Both lists at once: one round trip instead of two.
      final res = await Future.wait([
        dio.get('/menu/categories'),
        dio.get('/menu/items'),
      ]);
      final sig = jsonEncode([res[0].data, res[1].data]);
      if (sig == _lastSyncSig && fromCache) return;
      _lastSyncSig = sig;
      _applyMenu(res[0].data, res[1].data, emit);
      _writeCache(sig);
    } catch (err) {
      debugPrint('Menu load error: $err');
      // The saved menu is already on screen: stay quiet, LiveSync retries.
      if (fromCache) return;
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(err, fallback: LocaleCubit.l10n.menuLoadFailed),
        ),
      );
    }
  }

  // ================= CATEGORY =================

  Future<void> _onCategorySelected(
    MenuCategorySelected e,
    Emitter<MenuState> emit,
  ) async {
    emit(
      state.copyWith(
        loading: true,
        selectedCategoryId: e.categoryId,
        error: null,
      ),
    );

    final filtered = _applyFilters(
      categoryId: e.categoryId,
      query: state.searchQuery,
    );

    emit(state.copyWith(loading: false, items: filtered));
  }

  // ================= SEARCH =================

  void _onSearchChanged(MenuSearchChanged e, Emitter<MenuState> emit) {
    final filtered = _applyFilters(
      categoryId: state.selectedCategoryId,
      query: e.query,
    );

    emit(state.copyWith(searchQuery: e.query, items: filtered));
  }

  // ================= LIVE SYNC =================

  bool _syncing = false;
  String? _lastSyncSig;

  Future<void> _onSynced(MenuSynced e, Emitter<MenuState> emit) async {
    if (_syncing || state.loading || state.categories.isEmpty) return;
    _syncing = true;
    try {
      final res = await Future.wait([
        dio.get('/menu/categories'),
        dio.get('/menu/items'),
      ]);

      // Nothing changed in the dashboard → don't rebuild (no flicker).
      final sig = jsonEncode([res[0].data, res[1].data]);
      if (sig == _lastSyncSig) return;
      _lastSyncSig = sig;
      _applyMenu(res[0].data, res[1].data, emit);
      _writeCache(sig);
    } catch (err) {
      debugPrint('Menu sync skipped: $err');
    } finally {
      _syncing = false;
    }
  }

  // ================= REFRESH =================

  Future<void> _onRefreshed(MenuRefreshed e, Emitter<MenuState> emit) async {
    // If the first load failed there are no categories yet → do a full load.
    if (state.categories.isEmpty) {
      return _onStarted(MenuStarted(), emit);
    }

    emit(state.copyWith(loading: true, error: null));

    try {
      final res = await Future.wait([
        dio.get('/menu/categories'),
        dio.get('/menu/items'),
      ]);
      final sig = jsonEncode([res[0].data, res[1].data]);
      _lastSyncSig = sig;
      _applyMenu(res[0].data, res[1].data, emit);
      _writeCache(sig);
    } catch (err) {
      debugPrint('Menu refresh error: $err');
      emit(
        state.copyWith(
          loading: false,
          error: friendlyError(
            err,
            fallback: LocaleCubit.l10n.dishesRefreshFailed,
          ),
        ),
      );
    }
  }

  // ================= FILTER ENGINE =================

  List<MenuItemModel> _applyFilters({String? categoryId, String query = ''}) {
    final q = query.toLowerCase();

    final list = _allItems.where((item) {
      final categoryMatch =
          categoryId == null ||
          (categoryId == FavoritesCubit.categoryId
              ? _favorites.contains(item.id)
              : item.categoryId == categoryId);

      final name = item.name.toLowerCase();
      final desc = (item.description ?? '').toLowerCase();

      final searchMatch = q.isEmpty || name.contains(q) || desc.contains(q);

      return categoryMatch && searchMatch;
    }).toList();
    // Unavailable items go to the end, so the first things a customer sees
    // can actually be ordered. (Stable: the server's order is kept otherwise.)
    return [...list.where((i) => !i.soldOut), ...list.where((i) => i.soldOut)];
  }
}
