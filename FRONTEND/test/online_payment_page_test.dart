// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_bloc.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_state.dart';
import 'package:flutter_foodapp/presentation/payments/pages/online_payment_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

final _baklava = MenuItemModel(
  id: '1',
  serverId: 1,
  name: 'Baklava',
  price: 1000,
  image: '',
  categoryId: 'c',
  description: '',
);

Future<PaymentBloc> _pump(WidgetTester t, PaymentStep step) async {
  final pay = PaymentBloc()..emit(PaymentState(amount: 1800, step: step));
  final cart = CartBloc()
    ..emit(
      CartState(
        items: [CartItem(item: _baklava, qty: 2)],
        subtotal: 2000,
        discount: 200,
        promoCode: 'SALE',
        total: 1800,
      ),
    );
  await t.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => LocaleCubit()),
        BlocProvider<CartBloc>.value(value: cart),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: OnlinePaymentPage(
          amount: 1800,
          addressText: 'Art',
          debugBloc: pay,
        ),
      ),
    ),
  );
  for (var i = 0; i < 15; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  return pay;
}

void main() {
  testWidgets('shows amount, order summary, method and pay button', (t) async {
    await _pump(t, PaymentStep.idle);
    expect(find.text('1 800 ₽'), findsWidgets); // hero + total row
    expect(find.text('2× Baklava'), findsOneWidget);
    expect(find.text('Discount · SALE'), findsOneWidget);
    expect(find.text('−200 ₽'), findsOneWidget);
    expect(find.text('Online payment (bank card)'), findsOneWidget);
    expect(find.textContaining('Pay order'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('busy: shows the current step and hides the pay button', (
    t,
  ) async {
    final pay = await _pump(t, PaymentStep.creatingOrder);
    expect(find.text('Creating your order…'), findsOneWidget);
    expect(find.textContaining('Pay order'), findsNothing);

    pay.emit(pay.state.copyWith(step: PaymentStep.verifyingPayment));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Checking your payment…'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
