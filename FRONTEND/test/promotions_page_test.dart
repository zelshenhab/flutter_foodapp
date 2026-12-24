// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_bloc.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_state.dart';
import 'package:flutter_foodapp/presentation/promos/models/promo.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('promo card: discount badge, tags, tap code to copy', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final bloc = PromosBloc()
      ..emit(
        PromosState(
          promos: [
            Promo(
              id: '1',
              title: 'Baklava',
              description: 'Sweet deal',
              type: PromoType.fixed,
              amount: 200,
              code: 'BAKLAVA200',
              minSubtotal: 1500,
              validTo: DateTime.now().add(const Duration(days: 1)),
            ),
          ],
        ),
      );
    await t.pumpWidget(
      BlocProvider(
        create: (_) => LocaleCubit(),
        child: MaterialApp(
          locale: const Locale('ru'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: PromotionsPage(debugBloc: bloc),
        ),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('200 ₽'), findsOneWidget); // badge after count-up
    expect(find.text('Скоро закончится'), findsOneWidget);
    expect(find.text('Заказ от 1 500 ₽'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);

    await t.tap(find.text('BAKLAVA200'));
    await t.pump(const Duration(milliseconds: 400));
    expect(copied, 'BAKLAVA200');
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    // Goes back to the copy icon after a moment.
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
