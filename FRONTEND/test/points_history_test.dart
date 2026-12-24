import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/profile/models/loyalty_entry.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/profile_blocks.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _history = [
  LoyaltyEntry(
    type: 'earned',
    points: 125,
    orderId: 1043,
    createdAt: DateTime(2026, 12, 11, 14, 30),
  ),
  LoyaltyEntry(
    type: 'redeemed',
    points: -300,
    orderId: 1043,
    createdAt: DateTime(2026, 12, 11, 14, 29),
  ),
  LoyaltyEntry(
    type: 'admin_adjustment',
    points: 200,
    description: 'Извините за долгое ожидание вашего заказа сегодня',
    createdAt: DateTime(2026, 12, 3, 12),
  ),
  LoyaltyEntry(type: 'welcome', points: 500, createdAt: DateTime(2026, 11, 1)),
];

Future<void> _open(WidgetTester t, String lang, List<LoyaltyEntry> h) async {
  SharedPreferences.setMockInitialValues({});
  LoyaltyRules.debugSetPointsPerThousand(50);
  t.view.physicalSize = const Size(320, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    BlocProvider(
      create: (_) => LocaleCubit()..setLocale(lang),
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          TtMaterialLocalizationsDelegate(),
          TtCupertinoLocalizationsDelegate(),
          TtWidgetsLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showPointsHistory(c, h, balance: 525),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  for (var i = 0; i < 15; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  for (final lang in ['ru', 'en', 'ar', 'tt', 'es']) {
    testWidgets('points history sheet fits ($lang)', (t) async {
      await _open(t, lang, _history);
      expect(t.takeException(), isNull);
      expect(find.text('525'), findsOneWidget); // balance
      expect(find.text('+825'), findsOneWidget); // earned total
      expect(find.text('−300'), findsWidgets); // spent total + the row
    });
  }

  testWidgets('empty history shows the hint', (t) async {
    await _open(t, 'ru', const []);
    expect(t.takeException(), isNull);
    expect(
      find.text(
        'Пока нет операций. Баллы начисляются за каждый оплаченный заказ.',
      ),
      findsOneWidget,
    );
  });
}
