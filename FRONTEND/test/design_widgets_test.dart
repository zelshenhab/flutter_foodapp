// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/earn_points_hint.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/suggestions_strip.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_state.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_item_tile.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_banner_carousel.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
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
      home: Scaffold(body: child),
    );

MenuItemModel _item(int id, String name, num price, String cat, {bool soldOut = false}) =>
    MenuItemModel(
      id: 'i$id',
      serverId: id,
      name: name,
      price: price,
      image: '',
      categoryId: cat,
      soldOut: soldOut,
    );

void main() {
  final all = [
    _item(1, 'Пахлава', 900, 'baklava'),
    _item(2, 'Печенье', 300, 'cookies'),
    _item(3, 'Чай', 400, 'drinks'),
    _item(4, 'Эспрессо', 150, 'drinks'),
    _item(5, 'Нет сегодня', 100, 'cookies', soldOut: true),
  ];

  Future<void> pumpWith(WidgetTester t, Widget child, {List<CartItem> cart = const [], int? points}) async {
    final menu = MenuBloc()..emit(MenuState(allItems: all));
    final cartBloc = CartBloc()..emit(CartState(items: cart, availablePoints: points, total: 2000));
    await t.pumpWidget(_app(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: menu),
        BlocProvider.value(value: cartBloc),
      ],
      child: child,
    )));
    await t.pumpAndSettle();
  }

  testWidgets('suggestions: drinks first, skips sold-out and items in cart', (t) async {
    await pumpWith(
      t,
      const SuggestionsStrip(title: 'Ещё'),
      cart: [CartItem(item: all[0], qty: 1)],
    );
    final names = t.widgetList<Text>(find.byType(Text)).map((w) => w.data).toList();
    expect(names.contains('Пахлава'), isFalse); // already in the cart
    expect(names.contains('Нет сегодня'), isFalse); // unavailable
    // drinks (cheapest first), then other extras
    final order = ['Эспрессо', 'Чай', 'Печенье'].map(names.indexOf).toList();
    expect(order.every((i) => i >= 0), isTrue);
    expect(order[0] < order[1] && order[1] < order[2], isTrue);
  });

  testWidgets('points banner: shown only when the customer has points', (t) async {
    await pumpWith(t, const MenuBannerCarousel(debugIsGuest: false), points: 450);
    // Offer first, then points: swipe to the second slide.
    await t.drag(find.byType(PageView), const Offset(-600, 0));
    await t.pumpAndSettle();
    expect(find.text('У вас 450 баллов'), findsOneWidget);
    await pumpWith(
      t,
      const MenuBannerCarousel(key: ValueKey('none'), debugIsGuest: false),
      points: 0,
    );
    expect(find.text('У вас 450 баллов', skipOffstage: false), findsNothing);
  });

  testWidgets('earn hint uses the dashboard rate', (t) async {
    LoyaltyRules.debugSetPointsPerThousand(50);
    await pumpWith(t, const EarnPointsHint());
    expect(find.text('За этот заказ вы получите +100 баллов'), findsOneWidget);
  });

  testWidgets('unavailable item: blurred photo, badge, no add button', (t) async {
    await t.pumpWidget(_app(SizedBox(
      width: 360,
      child: MenuItemTile(item: all[4], onAdd: () {}),
    )));
    await t.pumpAndSettle();
    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(find.text('Сейчас нет'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsNothing);
  });
}
