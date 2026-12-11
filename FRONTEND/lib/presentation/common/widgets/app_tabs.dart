/// Lets a screen inside the app shell switch tabs (e.g. "Browse the menu" in
/// an empty cart). 0 = menu, 1 = cart, 2 = profile.
class AppTabs {
  AppTabs._();

  /// Set by the app shell while it is on screen.
  static void Function(int index)? handler;

  static void go(int index) => handler?.call(index);
}
