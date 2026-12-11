import 'package:equatable/equatable.dart';

abstract class MenuEvent extends Equatable {
  const MenuEvent();
  @override
  List<Object?> get props => [];
}

class MenuStarted extends MenuEvent {}

class MenuCategorySelected extends MenuEvent {
  final String categoryId;
  const MenuCategorySelected(this.categoryId);
  @override
  List<Object?> get props => [categoryId];
}

class MenuRefreshed extends MenuEvent {}

/// Background sync with the admin dashboard: reloads categories + items
/// without showing a loader or errors (runs every minute / on app resume).
class MenuSynced extends MenuEvent {}

class MenuSearchChanged extends MenuEvent {
  final String query;

  const MenuSearchChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// The customer's hearted items changed (filters the "Favorites" tab).
class MenuFavoritesChanged extends MenuEvent {
  final Set<String> ids;
  const MenuFavoritesChanged(this.ids);

  @override
  List<Object?> get props => [ids];
}
