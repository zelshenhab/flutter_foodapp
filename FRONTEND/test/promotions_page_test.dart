// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_bloc.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_state.dart';
import 'package:flutter_foodapp/presentation/promos/models/promo.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('promo coupon: shows discount, tap the code to copy it', (
    t,
  ) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    final bloc = PromosBloc()
      ..emit(
        PromosState(
          promos: [
            Promo(
              id: '1',
              title: '200 ₽ на пахлаву',
              description: 'Ассорти',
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
          theme: buildAppTheme(),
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
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('−200 ₽'), findsOneWidget);
    expect(find.text('Скоро закончится'), findsOneWidget);
    expect(find.text('Заказ от 1 500 ₽'), findsOneWidget);

    await t.tap(find.text('BAKLAVA200'));
    await t.pump(const Duration(milliseconds: 300));
    expect(copied, 'BAKLAVA200');
    expect(find.text('Код BAKLAVA200 скопирован'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    expect(t.takeException(), isNull);
  });
}
