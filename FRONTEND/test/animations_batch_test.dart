// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/summary_panel.dart';
import 'package:flutter_foodapp/presentation/common/widgets/gold_refresh.dart';
import 'package:flutter_foodapp/presentation/common/widgets/offline_banner.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/favorite_button.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, {CartBloc? cart}) => MultiBlocProvider(
  providers: [
    BlocProvider(create: (_) => FavoritesCubit()),
    BlocProvider<CartBloc>(create: (_) => cart ?? CartBloc()),
  ],
  child: MaterialApp(
    theme: buildAppTheme(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('ru')],
    home: home,
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('offline bar shows only when offline', (t) async {
    await t.pumpWidget(
      _app(
        const OfflineBanner(
          debugOnline: false,
          child: Scaffold(body: Text('page')),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Нет подключения к интернету'), findsOneWidget);
    expect(find.text('page'), findsOneWidget);

    await t.pumpWidget(
      _app(
        const OfflineBanner(
          key: ValueKey('online'),
          debugOnline: true,
          child: Scaffold(body: Text('page')),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Нет подключения к интернету'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'gold pull-to-refresh calls onRefresh and hides again',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        _app(
          Scaffold(
            body: GoldRefresh(
              onRefresh: () async {
                calls++;
                await Future<void>.delayed(const Duration(milliseconds: 300));
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 30; i++) ListTile(title: Text('r$i')),
                ],
              ),
            ),
          ),
        ),
      );
      // A short pull does nothing.
      await t.drag(find.text('r1'), const Offset(0, 60));
      await t.pumpAndSettle();
      expect(calls, 0);

      await t.drag(find.text('r1'), const Offset(0, 400));
      await t.pump();
      expect(find.byType(Image), findsOneWidget); // the logo is showing
      await t.pumpAndSettle();
      expect(calls, 1);
      expect(find.byType(Image), findsNothing);
      expect(t.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'gold pull-to-refresh works with iOS bounce',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        _app(
          Scaffold(
            body: GoldRefresh(
              onRefresh: () async => calls++,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 30; i++) ListTile(title: Text('r$i')),
                ],
              ),
            ),
          ),
        ),
      );
      await t.drag(find.text('r1'), const Offset(0, 400));
      await t.pumpAndSettle();
      expect(calls, 1);
      expect(t.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('green "back online" bar hides after 2s even with repeats', (
    t,
  ) async {
    final changes = StreamController<List<ConnectivityResult>>();
    await t.pumpWidget(
      _app(
        OfflineBanner(
          debugChanges: changes.stream,
          child: const Scaffold(body: Text('page')),
        ),
      ),
    );
    changes.add([ConnectivityResult.none]);
    await t.pumpAndSettle();
    expect(find.text('Нет подключения к интернету'), findsOneWidget);

    changes.add([ConnectivityResult.wifi]);
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Снова онлайн'), findsOneWidget);
    // The phone reports "online" again (e.g. mobile data joined).
    changes.add([ConnectivityResult.wifi, ConnectivityResult.mobile]);
    await t.pump(const Duration(milliseconds: 500));
    changes.add([ConnectivityResult.mobile]);
    await t.pump(const Duration(milliseconds: 1200));
    await t.pumpAndSettle();
    expect(find.text('Снова онлайн'), findsNothing);
    expect(find.text('Нет подключения к интернету'), findsNothing);
    await changes.close();
    expect(t.takeException(), isNull);
  });

  testWidgets('heart toggles with its burst, no errors', (t) async {
    await t.pumpWidget(
      _app(
        const Scaffold(
          body: Center(child: FavoriteButton(itemId: 'x1')),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byType(FavoriteButton));
    await t.pump(const Duration(milliseconds: 120));
    await t.pumpAndSettle();
    final ctx = t.element(find.byType(FavoriteButton));
    expect(ctx.read<FavoritesCubit>().isFavorite('x1'), isTrue);
    await t.tap(find.byType(FavoriteButton));
    await t.pumpAndSettle();
    expect(ctx.read<FavoritesCubit>().isFavorite('x1'), isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('promo: total counts down to the new price', (t) async {
    final cart = CartBloc();
    cart.emit(const CartState(subtotal: 2000, total: 2000));
    await t.pumpWidget(_app(const Scaffold(body: SummaryPanel()), cart: cart));
    await t.pumpAndSettle();
    expect(find.text('2 000 ₽'), findsWidgets);

    cart.emit(
      const CartState(
        subtotal: 2000,
        discount: 500,
        total: 1500,
        promoCode: 'SWEET',
      ),
    );
    await t.pump(const Duration(milliseconds: 200));
    // Mid-way: neither the old nor the final total yet.
    expect(find.text('1 500 ₽'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('1 500 ₽'), findsOneWidget);
    expect(find.text('-500 ₽'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
