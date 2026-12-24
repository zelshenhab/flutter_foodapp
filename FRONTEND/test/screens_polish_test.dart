import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/pages/cart_page.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_event.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/item_details_sheet.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_failed_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Image? _logo(WidgetTester t) {
  for (final w in t.widgetList<Image>(find.byType(Image))) {
    final p = w.image;
    if (p is AssetImage && p.assetName.contains('logo_gold')) return w;
    if (p is ResizeImage &&
        p.imageProvider is AssetImage &&
        (p.imageProvider as AssetImage).assetName.contains('logo_gold')) {
      return w;
    }
  }
  return null;
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('menu: the saved menu shows at once, even offline', () async {
    final cats = {
      'data': [
        {'id': 'c1', 'title': 'Пахлава'},
      ],
    };
    final items = {
      'data': [
        {
          'id': 'i1',
          'name': 'Пахлава с орехом',
          'price': 500,
          'image': '',
          'categoryId': 'c1',
          'serverId': 1,
        },
      ],
    };
    SharedPreferences.setMockInitialValues({
      MenuBloc.cacheKey: jsonEncode([cats, items]),
    });
    final bloc = MenuBloc()..add(MenuStarted());
    // The test environment refuses real HTTP: the server is "unreachable".
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(bloc.state.categories.single.title, 'Пахлава');
    expect(bloc.state.items.single.name, 'Пахлава с орехом');
    expect(bloc.state.error, isNull, reason: 'cached menu → no error screen');
    expect(bloc.state.loading, isFalse);
    await bloc.close();
  });

  testWidgets('item without a photo: short header with the gold logo', (
    t,
  ) async {
    await t.pumpWidget(
      BlocProvider(
        create: (_) => FavoritesCubit(),
        child: _app(
          Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showItemDetails(
                  context,
                  item: MenuItemModel(
                    id: 'x',
                    serverId: 1,
                    name: 'Набор',
                    price: 900,
                    image: '',
                    categoryId: 'c',
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(_logo(t), isNotNull);
    expect(find.textContaining('900'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('guest cart: title, sign in and browse the menu', (t) async {
    await t.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => CartBloc()),
          BlocProvider(create: (_) => BranchCubit()),
        ],
        child: _app(const CartPage()),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Войдите, чтобы заказать'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    expect(find.text('Открыть меню'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('payment failed: the server reason is shown in its own box', (
    t,
  ) async {
    await t.pumpWidget(
      _app(const PaymentFailedPage(reason: 'Недостаточно средств')),
    );
    await t.pumpAndSettle();
    expect(find.text('Недостаточно средств'), findsOneWidget);
    expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
    expect(find.text('Связаться с поддержкой'), findsOneWidget);
  });
}
