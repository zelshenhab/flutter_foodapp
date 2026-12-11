import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';

/// Reach the app shell from screens pushed on top of it (order history,
/// sheets…), which don't see the shell's BlocProviders.
class AppTabs {
  AppTabs._();

  /// Set by the app shell while it is on screen.
  static void Function(int index)? handler;
  static CartBloc? cart;
  static MenuBloc? menu;

  /// 0 = menu, 1 = cart, 2 = profile.
  static void go(int index) => handler?.call(index);
}
