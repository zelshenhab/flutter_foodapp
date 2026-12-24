import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/edit_name_sheet.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

Future<List<String?>> _open(
  WidgetTester t, {
  String lang = 'en',
  double scale = 1,
}) async {
  final results = <String?>[];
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
                  await showEditNameSheet(
                    c,
                    currentName: 'Alex',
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
  await _settle(t);
  return results;
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

ElevatedButton _save(WidgetTester t) => t.widget<ElevatedButton>(
  find.byWidgetPredicate((w) => w is ElevatedButton),
);

Future<void> _tapSave(WidgetTester t) async {
  await t.ensureVisible(find.text('Save'));
  await t.pump();
  await t.tap(find.text('Save'));
  await _settle(t);
}

void main() {
  testWidgets('save is off until the name changes; returns the new name', (
    t,
  ) async {
    final results = await _open(t);
    expect(_save(t).onPressed, isNull);
    expect(
      find.text("Your email is used to sign in and can't be changed"),
      findsOneWidget,
    );

    await t.enterText(find.byType(TextField), '  Maria  ');
    await t.pump();
    expect(find.text('M'), findsOneWidget); // live initial
    expect(_save(t).onPressed, isNotNull);

    await _tapSave(t);
    expect(results, ['Maria']);
  });

  testWidgets('an empty name shows an error and keeps the sheet open', (
    t,
  ) async {
    final results = await _open(t);
    await t.enterText(find.byType(TextField), '   ');
    await t.pump();
    await _tapSave(t);
    expect(results, isEmpty);
    expect(find.byType(EditNameSheet), findsOneWidget);
    final field = t.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.errorText, 'Enter name');

    // Typing again clears the error.
    await t.enterText(find.byType(TextField), 'Ann');
    await t.pump();
    expect(
      t.widget<TextField>(find.byType(TextField)).decoration?.errorText,
      isNull,
    );
  });

  for (final lang in LocaleCubit.supportedCodes) {
    testWidgets('fits a small phone with large text: $lang', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await _open(t, lang: lang, scale: 1.3);
      expect(t.takeException(), isNull);
      expect(find.byType(EditNameSheet), findsOneWidget);
    });
  }
}
