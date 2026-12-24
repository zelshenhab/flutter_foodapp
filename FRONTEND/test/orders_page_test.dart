// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_bloc.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_state.dart';
import 'package:flutter_foodapp/presentation/orders/models/order_item.dart';
import 'package:flutter_foodapp/presentation/orders/models/order_model.dart';
import 'package:flutter_foodapp/presentation/orders/pages/orders_page.dart';
import 'package:flutter_foodapp/presentation/orders/widgets/order_card.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

OrderModel _o(int id, String status) => OrderModel(
  id: id,
  userId: 1,
  status: status,
  paymentMethod: 'card',
  paymentStatus: 'Paid',
  subtotal: 1000,
  discount: 0,
  deliveryFee: 0,
  total: 1000,
  addressText: 'Branch',
  createdAt: DateTime(2026, 12, 11, 14, 30),
  items: const [
    OrderItem(
      id: 1,
      orderId: 1,
      menuItemId: 1,
      title: 'Baklava',
      unitPrice: 500,
      quantity: 2,
      lineTotal: 1000,
    ),
  ],
);

Future<void> _pump(WidgetTester t, List<OrderModel> orders) async {
  await t.pumpWidget(
    BlocProvider(
      create: (_) => LocaleCubit(),
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: OrdersPage(
          debugBloc: OrdersBloc()..emit(OrdersState(orders: orders)),
        ),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('splits active and past orders into two sections', (t) async {
    await _pump(t, [
      _o(3, 'preparing'),
      _o(2, 'completed'),
      _o(1, 'cancelled'),
    ]);
    final l = AppLocalizations.of(t.element(find.byType(OrdersPage)));
    expect(find.text(l.ordersNow), findsOneWidget);
    expect(find.text(l.ordersHistory), findsOneWidget);
    expect(find.byType(OrderCard), findsNWidgets(3));
    expect(find.text('2× Baklava'), findsNWidgets(3));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('shows only history when nothing is active', (t) async {
    await _pump(t, [_o(2, 'completed')]);
    final l = AppLocalizations.of(t.element(find.byType(OrdersPage)));
    expect(find.text(l.ordersNow), findsNothing);
    expect(find.text(l.ordersHistory), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('empty state shows the menu button', (t) async {
    await _pump(t, const []);
    final l = AppLocalizations.of(t.element(find.byType(OrdersPage)));
    expect(find.text(l.noOrdersYet), findsOneWidget);
    expect(find.text(l.noOrdersSub), findsOneWidget);
    expect(find.text(l.browseMenu), findsOneWidget);
    expect(find.byType(OrderCard), findsNothing);
  });
}
