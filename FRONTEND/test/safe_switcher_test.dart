// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/checkout_bar.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A → B → A → B… faster than the fade: the stock AnimatedSwitcher ends up
/// holding two "A" children and throws "Duplicate keys found" (the checkout
/// bar test below fails that way with AnimatedSwitcher).
Widget _toggle(bool a) {
  final child = a
      ? const SizedBox(key: ValueKey('loading'), width: 10, height: 10)
      : const Text('label', key: ValueKey('label'));
  return MaterialApp(
    home: Center(
      child: SafeSwitcher(
        duration: const Duration(milliseconds: 250),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('SafeSwitcher survives fast toggles', (t) async {
    for (var i = 0; i < 12; i++) {
      await t.pumpWidget(_toggle(i.isEven));
      await t.pump(const Duration(milliseconds: 20));
    }
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('loading')), findsNothing);
    expect(find.text('label'), findsOneWidget);
  });

  testWidgets('checkout bar: cart loading flickers while deleting fast', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final cart = CartBloc();
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cart),
          BlocProvider(create: (_) => BranchCubit()),
        ],
        child: MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Scaffold(bottomNavigationBar: CheckoutBar(onCheckout: () {})),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      cart.emit(CartState(loading: i.isEven, subtotal: 1000, total: 1000));
      await t.pump(const Duration(milliseconds: 25));
    }
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  });
}
