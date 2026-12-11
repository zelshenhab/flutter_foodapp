import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Menu items the customer marked with a heart. Kept on the device, so it
/// works for guests too.
class FavoritesCubit extends Cubit<Set<String>> {
  FavoritesCubit() : super(const {});

  /// Pseudo category shown first in the menu's category strip.
  static const categoryId = '__favorites';

  static const _key = 'favorite_item_ids';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    emit(Set.unmodifiable(prefs.getStringList(_key) ?? const <String>[]));
  }

  bool isFavorite(String itemId) => state.contains(itemId);

  Future<void> toggle(String itemId) async {
    final next = {...state};
    if (!next.remove(itemId)) next.add(itemId);
    emit(Set.unmodifiable(next));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, next.toList());
  }
}
