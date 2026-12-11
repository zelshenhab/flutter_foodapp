import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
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

  Future<void> _onStarted(MenuStarted event, Emitter<MenuState> emit) async {
    emit(state.copyWith(loading: true, error: null));

    try {
      final catsRes = await dio.get('/menu/categories');

      final catsList = (catsRes.data['data'] as List)
          .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final itemsRes = await dio.get('/menu/items');
      _lastSyncSig = jsonEncode([catsRes.data, itemsRes.data]);

      _allItems = (itemsRes.data['data'] as List)
          .map((e) => MenuItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final first = catsList.isNotEmpty ? catsList.first.id : null;

      final filtered = _applyFilters(categoryId: first, query: '');

      emit(
        state.copyWith(
          loading: false,
          categories: catsList,
          selectedCategoryId: first,
          items: filtered,
          allItems: _allItems,
        ),
      );
    } catch (err) {
      debugPrint('❌ Menu load error: $err');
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
      final catsRes = await dio.get('/menu/categories');
      final itemsRes = await dio.get('/menu/items');

      // Nothing changed in the dashboard → don't rebuild (no flicker).
      final sig = jsonEncode([catsRes.data, itemsRes.data]);
      if (sig == _lastSyncSig) return;
      _lastSyncSig = sig;

      final cats = (catsRes.data['data'] as List)
          .map((e) => Category.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _allItems = (itemsRes.data['data'] as List)
          .map((e) => MenuItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      // Keep the customer's category if it still exists.
      final selected =
          (state.selectedCategoryId == FavoritesCubit.categoryId ||
              cats.any((c) => c.id == state.selectedCategoryId))
          ? state.selectedCategoryId
          : (cats.isNotEmpty ? cats.first.id : null);

      emit(
        state.copyWith(
          categories: cats,
          selectedCategoryId: selected,
          items: _applyFilters(categoryId: selected, query: state.searchQuery),
          allItems: _allItems,
        ),
      );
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

    final id = state.selectedCategoryId;

    emit(state.copyWith(loading: true, error: null));

    try {
      final itemsRes = await dio.get('/menu/items');

      _allItems = (itemsRes.data['data'] as List)
          .map((e) => MenuItemModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final filtered = _applyFilters(categoryId: id, query: state.searchQuery);

      emit(
        state.copyWith(loading: false, items: filtered, allItems: _allItems),
      );
    } catch (err) {
      debugPrint('❌ Menu refresh error: $err');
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
