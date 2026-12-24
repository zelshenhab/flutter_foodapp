import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/delete_account_dialog.dart';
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
                onPressed: () async =>
                    results.add(await confirmDeleteAccount(c, points: 1250)),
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

ElevatedButton _deleteButton(WidgetTester t) => t.widget<ElevatedButton>(
  find.descendant(
    of: find.byType(DeleteAccountDialog),
    matching: find.byWidgetPredicate((w) => w is ElevatedButton),
  ),
);

void main() {
  testWidgets('delete stays disabled until "I understand" is ticked', (
    t,
  ) async {
    final results = await _open(t);
    expect(find.text('Your bonus points: 1250'), findsOneWidget);
    expect(_deleteButton(t).onPressed, isNull);

    await t.tap(find.text("I understand this can't be undone"));
    await t.pump(const Duration(milliseconds: 300));
    expect(_deleteButton(t).onPressed, isNotNull);

    await t.tap(find.text('Delete account'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(results, [true]);
    expect(find.byType(DeleteAccountDialog), findsNothing);
  });

  testWidgets('cancel returns false', (t) async {
    final results = await _open(t);
    await t.ensureVisible(find.text('Cancel'));
    await t.pump();
    await t.tap(find.text('Cancel'));
    for (var i = 0; i < 5; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(results, [false]);
  });

  for (final lang in LocaleCubit.supportedCodes) {
    testWidgets('fits a small phone with large text: $lang', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await _open(t, lang: lang, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(find.byType(DeleteAccountDialog), findsOneWidget);
    });
  }
}
