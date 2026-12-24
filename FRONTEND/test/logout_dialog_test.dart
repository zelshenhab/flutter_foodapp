import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/logout_dialog.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

Future<List<bool>> _open(
  WidgetTester t, {
  String lang = 'en',
  double scale = 1,
}) async {
  final results = <bool>[];
  await t.pumpWidget(
    BlocProvider(
      create: (_) => LocaleCubit(),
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
                onPressed: () async => results.add(
                  await confirmLogout(
                    c,
                    name: 'Alexandra Konstantinopolskaya',
                    email: 'alexandra.konstantinopolskaya@example.com',
                  ),
                ),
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
  return results;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows the account and confirms sign out', (t) async {
    final results = await _open(t);
    expect(find.text('Sign out?'), findsOneWidget);
    expect(
      find.text('alexandra.konstantinopolskaya@example.com'),
      findsOneWidget,
    );
    expect(find.text('Your orders and points stay saved'), findsOneWidget);
    await t.ensureVisible(find.text('Log out'));
    await t.pump();
    await t.tap(find.text('Log out'));
    await _settle(t);
    expect(results, [true]);
    expect(find.byType(LogoutDialog), findsNothing);
  });

  testWidgets('cancel keeps the customer signed in', (t) async {
    final results = await _open(t);
    await t.ensureVisible(find.text('Cancel'));
    await t.pump();
    await t.tap(find.text('Cancel'));
    await _settle(t);
    expect(results, [false]);
  });

  for (final lang in LocaleCubit.supportedCodes) {
    testWidgets('fits a small phone with large text: $lang', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await _open(t, lang: lang, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(find.byType(LogoutDialog), findsOneWidget);
    });
  }
}
