// Temporary entry point for store screenshots on a simulator. Delete after.
// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/l10n/locale_cubit.dart';
import 'package:flutter_foodapp/core/l10n/tt_material_fallback.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_bloc.dart';
import 'package:flutter_foodapp/presentation/auth/bloc/auth_state.dart';
import 'package:flutter_foodapp/presentation/auth/data/auth_service_contract.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/cart/pages/cart_page.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_state.dart';
import 'package:flutter_foodapp/presentation/menu/models/category.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/pages/menu_page.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_bloc.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_state.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_bloc.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_state.dart';
import 'package:flutter_foodapp/presentation/payments/pages/online_payment_page.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_state.dart';
import 'package:flutter_foodapp/presentation/profile/models/loyalty_entry.dart';
import 'package:flutter_foodapp/presentation/profile/pages/profile_page.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_bloc.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_state.dart';
import 'package:flutter_foodapp/presentation/promos/models/promo.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';
import 'package:flutter_foodapp/presentation/root/widgets/animated_bottom_bar.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_foodapp/core/services/secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Blocs that keep the state they are given (no network calls in screenshots).
class _Menu extends MenuBloc {
  _Menu(MenuState s) {
    emit(s);
  }
  @override
  void add(e) {}
}

class _Cart extends CartBloc {
  _Cart(CartState s) {
    emit(s);
  }
  @override
  void add(e) {}
}

class _Profile extends ProfileBloc {
  _Profile(ProfileState s) {
    emit(s);
  }
  @override
  void add(e) {}
}

class _Promos extends PromosBloc {
  _Promos(PromosState s) {
    emit(s);
  }
  @override
  void add(e) {}
}

class _Orders extends OrdersBloc {
  _Orders() {
    emit(const OrdersState());
  }
  @override
  void add(e) {}
}

class _Pay extends PaymentBloc {
  _Pay(PaymentState s) {
    emit(s);
  }
  @override
  void add(e) {}
}

class _Branch extends BranchCubit {
  _Branch(RestaurantBranch b) {
    emit(b);
  }
}

class _Config extends AppConfigCubit {
  _Config() {
    emit(const AppConfig(prepMinutes: 15));
  }
}

class _NoAuth implements IAuthService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

MenuItemModel _it(
  String id,
  String name,
  num price,
  String img,
  String cat, {
  String? d,
  bool hit = false,
}) => MenuItemModel(
  id: id,
  serverId: id.hashCode & 0xffff,
  name: name,
  price: price,
  image: 'assets/images/$img',
  categoryId: cat,
  description: d,
  popular: hit,
);

final nestM = _it(
  'g1',
  'Гнездо с фисташками',
  100,
  'gnezdo-pistachio-m.jpg',
  'gnezdo',
  d: 'Гнездо с фисташками, размер M',
  hit: true,
);
final nestKg = _it(
  'g2',
  'Гнездо с фисташками 1 кг',
  2500,
  'gnezdo-pistachio-1kg.jpg',
  'gnezdo',
  d: 'Гнездо с фисташками, 55–60 шт.',
  hit: true,
);
final nestCashew = _it(
  'g3',
  'Гнездо с кешью',
  100,
  'gnezdo-cashew-m.jpg',
  'gnezdo',
  d: 'Гнездо с кешью, размер M',
);
final nestHazel = _it(
  'g4',
  'Гнездо с фундуком',
  100,
  'gnezdo-hazelnut-m.jpg',
  'gnezdo',
  d: 'Гнездо с фундуком, размер M',
);
final kataifi = _it(
  'k1',
  'Катаифи с фисташками',
  300,
  'kataifi-pistachio.jpg',
  'kataifi',
  d: 'Хрустящее тесто катаифи с фисташкой',
);
final shabiyat = _it(
  's1',
  'Шабиет',
  250,
  'shabiyat.jpg',
  'shabiyat',
  d: 'Слоёный треугольник с кремом',
);
final roll = _it(
  'r1',
  'Пахлава рулет',
  200,
  'roll-walnut.jpg',
  'triangles-rolls',
  d: 'Рулет с грецким орехом',
);
final espresso = _it(
  'd1',
  'Эспрессо',
  150,
  'drinks/espresso.jpg',
  'drinks',
  d: '0,1 л',
);
final americano = _it(
  'd2',
  'Американо',
  200,
  'drinks/americano.jpg',
  'drinks',
  d: '0,2 л',
);
final sandCoffee = _it(
  'd3',
  'Кофе на песке',
  250,
  'drinks/sand-coffee.jpg',
  'drinks',
  d: '0,1 л',
);
final cappuccino = _it(
  'd4',
  'Капучино',
  250,
  'drinks/cappuccino.jpg',
  'drinks',
  d: '0,3 л',
);

final all = [
  nestM,
  nestKg,
  nestCashew,
  nestHazel,
  kataifi,
  shabiyat,
  roll,
  espresso,
  americano,
  sandCoffee,
  cappuccino,
];

final categories = [
  Category(id: 'gnezdo', title: 'Гнездо'),
  Category(id: 'shabiyat', title: 'Шабиет'),
  Category(id: 'kataifi', title: 'Катаифи'),
  Category(id: 'triangles-rolls', title: 'Рулеты'),
  Category(id: 'drinks', title: 'Напитки'),
];

MenuState get menuState => MenuState(
  categories: categories,
  selectedCategoryId: 'gnezdo',
  items: [nestM, nestKg, nestCashew, nestHazel],
  allItems: all,
);

final cartState = CartState(
  items: [
    CartItem(item: nestM, qty: 2),
    CartItem(item: espresso, qty: 1),
  ],
  subtotal: 350,
  total: 350,
);

final branch = const RestaurantBranch(
  id: 'm',
  name: 'Московский рынок',
  street: 'ул. Шамиля Усманова, 1',
  phone: '+7 (987) 291-33-66',
  openNow: true,
);

final profileState = ProfileState(
  name: 'Анна Смирнова',
  email: 'anna@example.com',
  loyaltyPoints: 300,
  loyaltyHistory: [
    LoyaltyEntry(
      type: 'welcome',
      points: 300,
      description: 'Приветственные баллы',
      createdAt: DateTime(2026, 12, 1),
    ),
  ],
);

final promos = [
  const Promo(
    id: '1',
    title: 'Скидка 30% на первый заказ',
    description: 'На заказ от 3 000 ₽, один раз для каждого клиента',
    type: PromoType.percent,
    amount: 30,
    code: 'FIRST30',
    minSubtotal: 3000,
    firstOrderOnly: true,
  ),
  Promo(
    id: '2',
    title: 'Скидка на повторный заказ',
    description: 'Спасибо, что возвращаетесь к нам!',
    type: PromoType.percent,
    amount: 25,
    code: 'REPEAT25',
    minSubtotal: 1000,
    validTo: DateTime(2027, 2, 11),
  ),
  const Promo(
    id: '3',
    title: 'Приветственная скидка',
    description: '10% на любой заказ в приложении',
    type: PromoType.percent,
    amount: 10,
    code: 'WELCOME10',
  ),
];

/// The app's bottom navigation, as in AppShell.
Widget shell(Widget page, int index) => Builder(
  builder: (c) {
    final l10n = c.l10n;
    return Scaffold(
      body: page,
      bottomNavigationBar: AnimatedBottomBar(
        currentIndex: index,
        onTap: (_) {},
        items: [
          AnimatedNavItem(
            icon: Icons.restaurant_menu_outlined,
            activeIcon: Icons.restaurant_menu,
            label: l10n.navMenu,
          ),
          AnimatedNavItem(
            icon: Icons.shopping_cart_outlined,
            activeIcon: Icons.shopping_cart,
            label: l10n.navCart,
            badge: 3,
          ),
          AnimatedNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  },
);

final screens = <String, Widget Function()>{
  '1_menu': () => shell(const MenuPage(), 0),
  '2_cart': () => shell(const CartPage(), 1),
  '3_pay': () => OnlinePaymentPage(
    amount: 350,
    addressText: 'Московский рынок, ул. Шамиля Усманова, 1',
    debugBloc: _Pay(
      const PaymentState(
        amount: 350,
        addressText: 'Московский рынок, ул. Шамиля Усманова, 1',
      ),
    ),
  ),
  '4_profile': () => shell(const ProfilePage(), 2),
  '5_promos': () => PromotionsPage(debugBloc: _Promos(PromosState(promos: promos))),
};


/// Opens [child] as a pushed page so it has its back arrow.
class _Pushed extends StatefulWidget {
  final Widget child;
  const _Pushed({required this.child});
  @override
  State<_Pushed> createState() => _PushedState();
}

class _PushedState extends State<_Pushed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).push(PageRouteBuilder(
        transitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => widget.child,
      ));
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList('favorite_item_ids', ['g1', 'k1', 'r1']);
  await appSecureStorage.write(key: 'auth_token', value: 'demo');
  LoyaltyRules.debugSetPointsPerThousand(50);
  runApp(const _Store());
}

class _Store extends StatefulWidget {
  const _Store();
  @override
  State<_Store> createState() => _StoreState();
}

class _StoreState extends State<_Store> {
  int i = 0;
  Timer? timer;
  final names = screens.keys.toList();

  @override
  void initState() {
    super.initState();
    _announce();
    timer = Timer.periodic(const Duration(seconds: 9), (_) {
      if (i + 1 >= names.length) {
        debugPrint('STORE_DONE');
        timer?.cancel();
        return;
      }
      setState(() => i++);
      _announce();
    });
  }

  void _announce() {
    final n = names[i];
    Future.delayed(const Duration(seconds: 6), () => debugPrint('STORE_SHOT $n'));
  }

  @override
  Widget build(BuildContext context) {
    final name = names[i];
    final fav = FavoritesCubit()..load();
    return MultiBlocProvider(
      key: ValueKey(name),
      providers: [
        BlocProvider(create: (_) => LocaleCubit()..emit(const Locale('ru'))),
        BlocProvider<BranchCubit>(create: (_) => _Branch(branch)),
        BlocProvider<AppConfigCubit>(create: (_) => _Config()),
        BlocProvider.value(value: fav),
        BlocProvider<ProfileBloc>(create: (_) => _Profile(profileState)),
        BlocProvider<CartBloc>(create: (_) => _Cart(cartState)),
        BlocProvider<MenuBloc>(create: (_) => _Menu(menuState)),
        BlocProvider<OrdersBloc>(create: (_) => _Orders()),
        BlocProvider(
          create: (_) => AuthBloc(_NoAuth())
            ..emit(const AuthState(email: 'anna@example.com')),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('ru'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          TtMaterialLocalizationsDelegate(),
          TtCupertinoLocalizationsDelegate(),
          TtWidgetsLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: name == '3_pay' || name == '5_promos'
            ? _Pushed(child: screens[name]!())
            : screens[name]!(),
      ),
    );
  }
}
