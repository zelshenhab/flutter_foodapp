import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/onboarding/pages/onboarding_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app() => BlocProvider(
  create: (_) => LocaleCubit(),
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
    routes: {'/login': (_) => const Scaffold(body: Text('LOGIN'))},
    home: const OnboardingPage(),
  ),
);

// The illustrations loop forever, so settle with plain pumps.
Future<void> _wait(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows once; Next ×2 then Get started → sign-in', (t) async {
    expect(await OnboardingPage.shouldShow(), isTrue);
    await t.pumpWidget(_app());
    await _wait(t);
    expect(find.text('Свежие сладости каждый день'), findsOneWidget);
    expect(find.text('Пропустить'), findsOneWidget);

    await t.tap(find.text('Далее'));
    await _wait(t);
    expect(find.text('Закажите за секунды'), findsOneWidget);

    await t.tap(find.text('Далее'));
    await _wait(t);
    expect(find.text('Копите баллы и экономьте'), findsOneWidget);
    expect(find.text('Начать'), findsOneWidget);

    await t.tap(find.text('Начать'));
    await _wait(t);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(await OnboardingPage.shouldShow(), isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('swipe works and Skip goes to sign-in', (t) async {
    await t.pumpWidget(_app());
    await _wait(t);
    await t.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await _wait(t);
    expect(find.text('Закажите за секунды'), findsOneWidget);

    await t.tap(find.text('Пропустить'));
    await _wait(t);
    expect(find.text('LOGIN'), findsOneWidget);
    expect(await OnboardingPage.shouldShow(), isFalse);
    expect(t.takeException(), isNull);
  });
}
