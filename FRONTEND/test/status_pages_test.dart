import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/common/widgets/list_skeleton.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_failed_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home) => MaterialApp(
      theme: buildAppTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: home,
    );

void main() {
  testWidgets('payment failed: retry + support + reassurance, fits small screens',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const PaymentFailedPage(reason: 'Платёж был отклонён.')));
    await t.pumpAndSettle();
    expect(find.text('Попробовать снова'), findsOneWidget);
    expect(find.text('Связаться с поддержкой'), findsOneWidget);
    expect(find.textContaining('вернём средства'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('card skeleton renders without overflow', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const Scaffold(body: CardListSkeleton())));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(CardListSkeleton), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
