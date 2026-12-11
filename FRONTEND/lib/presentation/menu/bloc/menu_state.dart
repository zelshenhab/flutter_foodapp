import 'package:equatable/equatable.dart';
import '../models/category.dart';
import '../models/menu_item.dart';

class MenuState extends Equatable {
  final bool loading;
  final String? error;
  final List<Category> categories;
  final String? selectedCategoryId;
  final List<MenuItemModel> items;
  final String searchQuery;

  /// Every item of the menu (all categories), for suggestions and category
  /// pictures. [items] is what the current category/search shows.
  final List<MenuItemModel> allItems;

  const MenuState({
    this.loading = false,
    this.error,
    this.categories = const [],
    this.selectedCategoryId,
    this.items = const [],
    this.searchQuery = '',
    this.allItems = const [],
  });

  MenuState copyWith({
    bool? loading,
    String? error,
    List<Category>? categories,
    String? selectedCategoryId,
    List<MenuItemModel>? items,
    String? searchQuery,
    List<MenuItemModel>? allItems,
  }) {
    return MenuState(
      loading: loading ?? this.loading,
      error: error,
      categories: categories ?? this.categories,
      selectedCategoryId: selectedCategoryId ?? this.selectedCategoryId,
      items: items ?? this.items,
      searchQuery: searchQuery ?? this.searchQuery,
      allItems: allItems ?? this.allItems,
    );
  }

  @override
  List<Object?> get props => [
    loading,
    error,
    categories,
    selectedCategoryId,
    items,
    searchQuery,
    allItems,
  ];
}
