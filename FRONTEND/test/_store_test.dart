// Temporary: renders store screenshots. Not part of the suite; delete after.
// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' hide Category;
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const out = String.fromEnvironment('OUT');
const ios = bool.fromEnvironment('IOS');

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

/// Clean status bar: 9:41, full signal, full battery.
class StatusBar extends StatelessWidget {
  final double height;
  const StatusBar({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    final time = Text(
      '9:41',
      style: TextStyle(
        color: white,
        fontSize: ios ? 17 : 14,
        fontWeight: ios ? FontWeight.w600 : FontWeight.w500,
        letterSpacing: ios ? -0.2 : 0,
      ),
    );
    final battery = Container(
      width: ios ? 27 : 9,
      height: ios ? 13 : 15,
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.circular(ios ? 4 : 2),
      ),
    );
    return IgnorePointer(
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.fromLTRB(ios ? 52 : 20, ios ? 20 : 0, ios ? 34 : 18, 0),
          child: Row(
            crossAxisAlignment: ios
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              Padding(padding: EdgeInsets.only(top: ios ? 1 : 0), child: time),
              const Spacer(),
              Padding(
                padding: EdgeInsets.only(top: ios ? 3 : 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.signal_cellular_alt_rounded, color: white, size: ios ? 19 : 16),
                    SizedBox(width: ios ? 5 : 4),
                    Icon(Icons.wifi_rounded, color: white, size: ios ? 19 : 16),
                    SizedBox(width: ios ? 6 : 4),
                    battery,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _fonts() async {
  final root = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  ByteData b(String p) => ByteData.view(File(p).readAsBytesSync().buffer);
  await (FontLoader('MaterialIcons')..addFont(Future.value(b('$root/MaterialIcons-Regular.otf')))).load();
  if (ios) {
    for (final fam in ['FlutterTest', 'Ahem', 'sans-serif', 'Arial', 'Helvetica', '.AppleSystemUIFont', 'system-ui', 'Roboto', 'CupertinoSystemText', 'CupertinoSystemDisplay', '.SF Pro Text', '.SF Pro Display', '.SF UI Text', '.SF UI Display']) {
      await (FontLoader(fam)..addFont(Future.value(b('/System/Library/Fonts/SFNS.ttf')))).load();
    }
  } else {
    final r = FontLoader('Roboto');
    for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf', 'Roboto-Light.ttf']) {
      if (File('$root/$f').existsSync()) r.addFont(Future.value(b('$root/$f')));
    }
    await r.load();
    final f = FontLoader('FlutterTest');
    for (final x in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']) {
      if (File('$root/$x').existsSync()) f.addFont(Future.value(b('$root/$x')));
    }
    await f.load();
  }
}

void main() {
  setUpAll(_fonts);
  for (final e in screens.entries) {
    testWidgets('store ${e.key}', (t) async {
      if (ios) debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      SharedPreferences.setMockInitialValues({
        'favorite_item_ids': ['g1', 'k1', 'r1'],
      });
      FlutterSecureStorage.setMockInitialValues({'auth_token': 'demo'});
      LoyaltyRules.debugSetPointsPerThousand(50);
      // iPhone 6.9" (1320x2868) or a 1080-wide Android phone.
      final size = ios ? const Size(440, 956) : const Size(412, 892);
      final dpr = ios ? 3.0 : 1080 / 412;
      t.view.physicalSize = size * dpr;
      t.view.devicePixelRatio = dpr;
      final top = ios ? 62.0 : 32.0;
      final bottom = ios ? 34.0 : 16.0;
      t.view.padding = FakeViewPadding(top: top * dpr, bottom: bottom * dpr);
      t.view.viewPadding = FakeViewPadding(top: top * dpr, bottom: bottom * dpr);

      final fav = FavoritesCubit();
      await t.runAsync(fav.load);
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MultiBlocProvider(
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
              builder: (c, child) => Stack(
                children: [
                  child!,
                  Positioned(left: 0, right: 0, top: 0, child: StatusBar(height: top)),
                ],
              ),
              home: e.key == '3_pay' || e.key == '5_promos'
                  ? _Pushed(child: e.value())
                  : e.value(),
            ),
          ),
        ),
      );
      // Decode the bundled photos for real, then let animations finish.
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() async {
          for (final el in find.byType(Image).evaluate()) {
            final w = el.widget as Image;
            await precacheImage(w.image, el);
          }
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await t.pump(const Duration(milliseconds: 500));
      }
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(seconds: 1));
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: dpr);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('$out/${ios ? 'ios' : 'android'}')..createSync(recursive: true);
        File('${dir.path}/${e.key}.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
      t.takeException();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 6));
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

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
