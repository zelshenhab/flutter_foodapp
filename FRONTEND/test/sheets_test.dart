// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/loyalty_card.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_sheet.dart';
import 'package:flutter_foodapp/presentation/common/widgets/branch_selector.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/profile_blocks.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branches = [
  RestaurantBranch(
    id: 'a',
    name: 'Московский рынок — главный вход со стороны парковки',
    street: 'ул. Шамиля Усманова 1, второй этаж, рядом с фудкортом',
    hours: '09:00–21:00',
  ),
  RestaurantBranch(
    id: 'b',
    name: 'ТЦ Весна Молл',
    street: 'ул. Азата Аббасова 4',
    openNow: false,
    opensAt: '10:00',
  ),
];

Future<BranchCubit> _open(
  WidgetTester t,
  String lang,
  double scale,
  bool branch,
) async {
  SharedPreferences.setMockInitialValues({});
  final bc = BranchCubit()..setBranches(_branches);
  await t.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider<BranchCubit>.value(value: bc),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          TtMaterialLocalizationsDelegate(),
          TtWidgetsLocalizationsDelegate(),
          TtCupertinoLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    branch ? showBranchPicker(c) : showLanguagePicker(c),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  return bc;
}

void main() {
  for (final lang in LocaleCubit.supportedCodes) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('sheets fit: $lang x$scale at 320px', (t) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        for (final branch in [false, true]) {
          await _open(t, lang, scale, branch);
          expect(t.takeException(), isNull, reason: 'branch=$branch');
          expect(find.byType(SheetOption), findsWidgets);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 1));
        }
      });
    }
  }

  testWidgets('tapping a branch selects it and closes the sheet', (t) async {
    final bc = await _open(t, 'ru', 1, true);
    expect(bc.state.id, 'a');
    await t.tap(find.text('ТЦ Весна Молл'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(bc.state.id, 'b');
    expect(find.byType(SheetOption), findsNothing);
  });

  testWidgets('language sheet: one option per language', (t) async {
    await _open(t, 'ru', 1, false);
    expect(
      find.byType(SheetOption),
      findsNWidgets(LocaleCubit.supportedCodes.length),
    );
  });

  for (final lang in LocaleCubit.supportedCodes) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('points redeem sheet fits: $lang x$scale at 320px', (
        t,
      ) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({});
        final cart = CartBloc()
          ..emit(const CartState(subtotal: 5000, availablePoints: 1240));
        await t.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => LocaleCubit()),
              BlocProvider<CartBloc>.value(value: cart),
            ],
            child: MaterialApp(
              locale: Locale(lang),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                TtMaterialLocalizationsDelegate(),
                TtWidgetsLocalizationsDelegate(),
                TtCupertinoLocalizationsDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (c, child) => MediaQuery(
                data: MediaQuery.of(
                  c,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(body: ListView(children: const [LoyaltyCard()])),
            ),
          ),
        );
        await t.pump(const Duration(seconds: 1));
        await t.tap(find.byType(OutlinedButton));
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(t.takeException(), isNull);
        // 100, 200, 300, 500 and "all" (1240 points, under 30% of 5000).
        expect(find.byType(SheetOption), findsNWidgets(5));
      });
    }
  }
}
