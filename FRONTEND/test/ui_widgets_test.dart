import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_item_tile.dart';
import 'package:flutter_foodapp/presentation/orders/widgets/order_card.dart';
import 'package:flutter_foodapp/presentation/root/widgets/animated_bottom_bar.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      // Hearts on menu items read the favorites list.
      builder: (c, child) => BlocProvider(create: (_) => FavoritesCubit(), child: child!),
      theme: buildAppTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: Directionality(
        textDirection: dir,
        child: Scaffold(body: Center(child: child)),
      ),
    );

final _item = MenuItemModel(
  id: 'baklava',
  serverId: 1,
  name: 'Пахлава ассорти с грецким орехом и фисташкой',
  price: 1250,
  image: 'assets/images/baklava-walnut-assorted.jpg',
  categoryId: 'bakhlava-box',
  description: 'Очень длинное описание товара, чтобы проверить обрезку текста',
);

void main() {
  testWidgets('bottom bar: tap switches tab once, badge shows', (t) async {
    var taps = <int>[];
    for (final dir in TextDirection.values) {
      taps = [];
      await t.pumpWidget(_wrap(
        SizedBox(
          width: 320,
          child: AnimatedBottomBar(
            currentIndex: 0,
            onTap: taps.add,
            items: const [
              AnimatedNavItem(
                  icon: Icons.restaurant_menu_outlined,
                  activeIcon: Icons.restaurant_menu,
                  label: 'Меню'),
              AnimatedNavItem(
                  icon: Icons.shopping_cart_outlined,
                  activeIcon: Icons.shopping_cart,
                  label: 'Корзина',
                  badge: 3),
              AnimatedNavItem(
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  label: 'Профиль'),
            ],
          ),
        ),
        dir: dir,
      ));
      await t.pumpAndSettle();
      expect(find.text('3'), findsOneWidget);
      await t.tap(find.byIcon(Icons.person_outline_rounded));
      await t.pumpAndSettle();
      expect(taps, [2]);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('menu tile: + adds once; stepper when in cart', (t) async {
    var adds = 0, inc = 0, dec = 0;
    await t.pumpWidget(_wrap(SizedBox(
      width: 320,
      child: MenuItemTile(item: _item, onAdd: () => adds++),
    )));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add_rounded));
    await t.pumpAndSettle();
    expect(adds, 1);

    await t.pumpWidget(_wrap(SizedBox(
      width: 320,
      child: MenuItemTile(
        item: _item,
        onAdd: () => adds++,
        quantity: 2,
        onIncrease: () => inc++,
        onDecrease: () => dec++,
      ),
    )));
    await t.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await t.tap(find.byIcon(Icons.add_rounded));
    await t.tap(find.byIcon(Icons.remove_rounded));
    await t.pumpAndSettle();
    expect([adds, inc, dec], [1, 1, 1]);
    expect(t.takeException(), isNull);
  });

  testWidgets('status chip renders every status without errors', (t) async {
    for (final s in ['pending', 'preparing', 'ready', 'completed', 'cancelled']) {
      await t.pumpWidget(_wrap(OrderStatusChip(status: s)));
      await t.pump(const Duration(milliseconds: 600));
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('menu tile: sold-out item shows badge, no add button', (t) async {
    var added = 0;
    final soldOut = MenuItemModel(
      id: 'x',
      serverId: 2,
      name: 'Шаурма',
      price: 400,
      image: 'assets/images/baklava-walnut-assorted.jpg',
      categoryId: 'c',
      soldOut: true,
    );
    expect(MenuItemModel.fromJson({
      'id': 'x', 'name': 'n', 'price': 1, 'image': 'i', 'categoryId': 'c',
      'soldOut': true,
    }).soldOut, isTrue);
    await t.pumpWidget(_wrap(SizedBox(
      width: 360,
      child: MenuItemTile(item: soldOut, onAdd: () => added++),
    )));
    await t.pumpAndSettle();
    expect(find.text('Сейчас нет'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
    expect(added, 0);
  });
}
