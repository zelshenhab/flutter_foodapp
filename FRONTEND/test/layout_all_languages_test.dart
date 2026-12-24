// Every main screen in every language, with normal and enlarged text, on a
// small phone: nothing may overflow.
// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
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
import 'package:flutter_foodapp/presentation/auth/pages/login_info_page.dart';
import 'package:flutter_foodapp/presentation/auth/pages/login_otp_page.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/pages/cart_page.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/checkout_bar.dart';
import 'package:flutter_foodapp/presentation/root/widgets/update_required_view.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/last_order_section.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_state.dart';
import 'package:flutter_foodapp/presentation/menu/models/category.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/pages/menu_page.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/closed_banner.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_item_tile.dart';
import 'package:flutter_foodapp/presentation/onboarding/pages/onboarding_page.dart';
import 'package:flutter_foodapp/presentation/orders/models/order_item.dart';
import 'package:flutter_foodapp/presentation/orders/models/order_model.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_bloc.dart';
import 'package:flutter_foodapp/presentation/orders/bloc/orders_state.dart';
import 'package:flutter_foodapp/presentation/orders/pages/orders_page.dart';
import 'package:flutter_foodapp/presentation/orders/widgets/order_card.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_bloc.dart';
import 'package:flutter_foodapp/presentation/payments/bloc/payment_state.dart';
import 'package:flutter_foodapp/presentation/payments/pages/online_payment_page.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_failed_page.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_success_page.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_state.dart';
import 'package:flutter_foodapp/presentation/profile/pages/profile_page.dart';
import 'package:flutter_foodapp/presentation/root/widgets/animated_bottom_bar.dart';
import 'package:flutter_foodapp/presentation/support/models/support_ticket.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_bloc.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_state.dart';
import 'package:flutter_foodapp/presentation/promos/models/promo.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';
import 'package:flutter_foodapp/presentation/support/pages/support_page.dart';
import 'package:flutter_foodapp/presentation/support/pages/ticket_chat_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Branch extends BranchCubit {
  _Branch(RestaurantBranch b) {
    emit(b);
  }
}

class _Config extends AppConfigCubit {
  _Config([AppConfig config = const AppConfig(prepMinutes: 15)]) {
    emit(config);
  }
}

final _item = MenuItemModel(
  id: 'x',
  serverId: 1,
  name: 'Пахлава ассорти с грецким орехом и фисташкой большая коробка',
  price: 12500,
  image: '',
  categoryId: 'c',
  description: 'Очень длинное описание товара, чтобы проверить обрезку текста',
);

final _menuItems = [
  MenuItemModel(
    id: 'p',
    serverId: 2,
    name: 'Пахлава ассорти с грецким орехом и фисташкой большая коробка',
    price: 12500,
    image: '',
    categoryId: 'c',
    description:
        'Очень длинное описание товара, чтобы проверить обрезку текста',
    popular: true,
  ),
  _item,
  MenuItemModel(
    id: 's',
    serverId: 3,
    name: 'Кунафа',
    price: 450,
    image: '',
    categoryId: 'c',
    soldOut: true,
  ),
];

/// Whole menu: header, carousel, categories, tiles (bestseller, in cart,
/// sold out) and the floating cart bar.
Widget _menu({String search = ''}) => MultiBlocProvider(
  providers: [
    BlocProvider<MenuBloc>(
      create: (_) => MenuBloc()
        ..emit(
          MenuState(
            categories: [
              Category(id: 'c', title: 'Восточные сладости'),
              Category(id: 'd', title: 'Подарочные наборы'),
            ],
            selectedCategoryId: 'c',
            items: _menuItems,
            allItems: _menuItems,
            searchQuery: search,
          ),
        ),
    ),
    BlocProvider<CartBloc>(
      create: (_) => CartBloc()
        ..emit(
          CartState(
            items: [CartItem(item: _item, qty: 12)],
            availablePoints: 12450,
          ),
        ),
    ),
  ],
  child: const MenuPage(),
);

final _order = OrderModel(
  id: 100234,
  userId: 1,
  status: 'ready',
  paymentMethod: 'card',
  paymentStatus: 'Paid',
  subtotal: 12500,
  discount: 0,
  deliveryFee: 0,
  total: 12500,
  addressText: 'ТЦ АРТ Центр, ул. Николая Ершова 62',
  createdAt: DateTime(2026, 12, 11, 14, 30),
  items: const [
    OrderItem(
      id: 1,
      orderId: 1,
      menuItemId: 1,
      title: 'Пахлава ассорти с грецким орехом',
      unitPrice: 6250,
      quantity: 2,
      lineTotal: 12500,
    ),
  ],
);

final _ticket = SupportTicket(
  id: 42,
  topic: 'order_issue',
  orderId: '100234',
  closed: false,
  updatedAt: DateTime(2026, 12, 11, 15),
  messages: [
    SupportMessage(
      fromAdmin: false,
      text: 'Здравствуйте! Заказ ещё не готов, хотя прошло 20 минут.',
      createdAt: DateTime(2026, 12, 11, 14),
    ),
    SupportMessage(
      fromAdmin: true,
      text: 'Извините за ожидание! Ваш заказ уже готов, подходите к стойке.',
      createdAt: DateTime(2026, 12, 11, 14, 5),
    ),
  ],
);

class _NoAuth implements IAuthService {
  @override
  dynamic noSuchMethod(Invocation i) => throw UnimplementedError();
}

final screens = <String, Widget Function()>{
  'menu': () => _menu(),
  'bottom bar': () => Builder(
    builder: (c) => Scaffold(
      bottomNavigationBar: AnimatedBottomBar(
        currentIndex: 1,
        onTap: (_) {},
        items: [
          AnimatedNavItem(
            icon: Icons.restaurant_menu_outlined,
            activeIcon: Icons.restaurant_menu,
            label: c.l10n.navMenu,
          ),
          AnimatedNavItem(
            icon: Icons.shopping_cart_outlined,
            activeIcon: Icons.shopping_cart,
            label: c.l10n.navCart,
            badge: 128,
          ),
          AnimatedNavItem(
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: c.l10n.navProfile,
            badge: 3,
          ),
        ],
      ),
    ),
  ),
  'menu search': () => _menu(search: 'пахлава'),
  'login': () => const LoginInfoPage(),
  'otp': () => const LoginOtpPage(),
  'profile': () => const ProfilePage(),
  'profile favorites': () => BlocProvider<MenuBloc>(
    create: (_) =>
        MenuBloc()..emit(MenuState(items: _menuItems, allItems: _menuItems)),
    child: Builder(
      builder: (c) {
        for (final it in _menuItems) {
          if (!c.read<FavoritesCubit>().isFavorite(it.id)) {
            c.read<FavoritesCubit>().toggle(it.id);
          }
        }
        return const ProfilePage();
      },
    ),
  ),
  'failed': () => const PaymentFailedPage(reason: 'Платёж был отклонён.'),
  'success': () => const PaymentSuccessPage(orderId: 100234, total: 12500),
  'success ready now': () => BlocProvider<AppConfigCubit>(
    create: (_) => _Config(const AppConfig()),
    child: const PaymentSuccessPage(orderId: 100234, total: 12500),
  ),
  'update required': () => UpdateRequiredView(onRetry: () async {}),
  'min order': () => MultiBlocProvider(
    providers: [
      BlocProvider<AppConfigCubit>(
        create: (_) => _Config(const AppConfig(minOrder: 150000)),
      ),
      BlocProvider<BranchCubit>(
        create: (_) =>
            _Branch(const RestaurantBranch(id: 'a', name: 'A', street: 'S')),
      ),
      BlocProvider<CartBloc>(
        create: (_) => CartBloc()
          ..emit(
            CartState(
              items: [CartItem(item: _item, qty: 1)],
              subtotal: 12500,
              total: 12500,
            ),
          ),
      ),
    ],
    child: Scaffold(
      body: const SizedBox(),
      bottomNavigationBar: CheckoutBar(onCheckout: () {}),
    ),
  ),
  'tile+closed': () => Scaffold(
    body: ListView(
      children: [
        const ClosedBanner(),
        MenuItemTile(item: _item, onAdd: () {}),
        MenuItemTile(
          item: _item,
          onAdd: () {},
          quantity: 12,
          onIncrease: () {},
          onDecrease: () {},
        ),
        OrderCard(order: _order, onTap: () {}),
      ],
    ),
    bottomNavigationBar: CheckoutBar(onCheckout: () {}),
  ),
  'orders': () => OrdersPage(
    debugBloc: OrdersBloc()
      ..emit(
        OrdersState(
          orders: [
            _order.copyWith(status: 'preparing'),
            _order.copyWith(status: 'completed'),
            _order.copyWith(status: 'cancelled'),
          ],
        ),
      ),
  ),
  'orders empty': () =>
      OrdersPage(debugBloc: OrdersBloc()..emit(const OrdersState())),
  'cart guest': () => const CartPage(),
  'last order': () => Scaffold(
    body: BlocProvider(
      create: (_) => OrdersBloc()..emit(OrdersState(orders: [_order])),
      child: ListView(children: const [LastOrderSection()]),
    ),
  ),
  'status error': () => Scaffold(
    body: StatusView.error(
      message: 'Нет соединения с сервером. Проверьте интернет.',
      actionLabel: 'Повторить',
      onAction: () {},
    ),
  ),
  'chat': () => TicketChatPage(ticket: _ticket),
  'support': () => const SupportPage(),
  'pay': () => BlocProvider(
    create: (_) => CartBloc()
      ..emit(
        CartState(
          items: [
            CartItem(item: _item, qty: 2),
            CartItem(item: _item, qty: 1),
            CartItem(item: _item, qty: 3),
            CartItem(item: _item, qty: 1),
          ],
          subtotal: 87500,
          discount: 12500,
          promoCode: 'VERYLONGPROMOCODE2026',
          pointsDiscount: 12450,
          appliedPoints: 12450,
          total: 62550,
        ),
      ),
    child: OnlinePaymentPage(
      amount: 62550,
      addressText: 'ТЦ АРТ Центр, ул. Николая Ершова 62',
      debugBloc: PaymentBloc()..emit(const PaymentState(amount: 62550)),
    ),
  ),
  'pay busy': () => OnlinePaymentPage(
    amount: 62550,
    debugBloc: PaymentBloc()
      ..emit(
        const PaymentState(amount: 62550, step: PaymentStep.openingPayment),
      ),
  ),
  'promos': () => PromotionsPage(
    debugBloc: PromosBloc()
      ..emit(
        PromosState(
          promos: [
            Promo(
              id: '1',
              title: 'Скидка 15% на первый заказ для новых клиентов',
              description: 'Для новых клиентов на любой заказ в приложении.',
              type: PromoType.percent,
              amount: 15,
              code: 'WELCOMEBAKLAVA15',
              minSubtotal: 1500,
              validTo: DateTime.now().add(const Duration(days: 1)),
              firstOrderOnly: true,
            ),
            const Promo(
              id: '2',
              title: 'Выходные',
              description: '',
              type: PromoType.fixed,
              amount: 12500,
              code: 'WEEKEND',
            ),
          ],
        ),
      ),
  ),
  'onboarding 1': () => const OnboardingPage(),
  'onboarding 2': () => const OnboardingPage(initialPage: 1),
  'onboarding 3': () => const OnboardingPage(initialPage: 2),
};

/// Real fonts from the Flutter SDK, so text widths match a phone (the default
/// test font is much wider and reports overflows that don't really happen).
final _fontDir =
    '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts';
final _haveFonts = File('$_fontDir/Roboto-Regular.ttf').existsSync();

Future<void> _fonts() async {
  if (!_haveFonts) return;
  final r = FontLoader('Roboto');
  for (final f in [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]) {
    final file = File('$_fontDir/$f');
    if (file.existsSync()) {
      r.addFont(Future.value(ByteData.view(file.readAsBytesSync().buffer)));
    }
  }
  await r.load();
  final m = FontLoader('MaterialIcons')
    ..addFont(
      Future.value(
        ByteData.view(
          File('$_fontDir/MaterialIcons-Regular.otf').readAsBytesSync().buffer,
        ),
      ),
    );
  await m.load();
}

void main() {
  setUpAll(_fonts);
  for (final lang in ['ar', 'ru', 'en', 'tt', 'es']) {
    for (final scale in [1.0, 1.3]) {
      for (final entry in screens.entries) {
        testWidgets(
          'layout: $lang, text x$scale, 320px — ${entry.key}',
          skip: !_haveFonts,
          (t) async {
            SharedPreferences.setMockInitialValues({});
            FlutterSecureStorage.setMockInitialValues({});
            LoyaltyRules.debugSetPointsPerThousand(50);
            t.view.physicalSize = const Size(320, 640);
            t.view.devicePixelRatio = 1;
            addTearDown(t.view.reset);
            final errors = <String>[];
            final old = FlutterError.onError;
            FlutterError.onError = (d) {
              final first = d.exceptionAsString().split('\n').first;
              if (!first.contains('overflowed')) return;
              final where = d
                  .toString()
                  .split('\n')
                  .firstWhere((l) => l.contains('lib/'), orElse: () => '')
                  .trim();
              errors.add('$first @ ${where.replaceAll(RegExp(r'.*lib/'), '')}');
            };
            final pb = ProfileBloc()
              ..emit(
                const ProfileState(
                  name: 'Александра Константинопольская',
                  email: 'alexandra.konstantinopolskaya@example.com',
                  loyaltyPoints: 12450,
                ),
              );
            final lc = LocaleCubit()..emit(Locale(lang));
            await t.pumpWidget(
              MultiBlocProvider(
                providers: [
                  BlocProvider.value(value: lc),
                  BlocProvider<BranchCubit>(
                    create: (_) => _Branch(
                      const RestaurantBranch(
                        id: 'a',
                        name: 'ТЦ АРТ Центр',
                        street: 'ул. Николая Ершова 62',
                        phone: '+7 (987) 291-33-66',
                        openNow: false,
                        opensAt: '10:00',
                      ),
                    ),
                  ),
                  BlocProvider<AppConfigCubit>(create: (_) => _Config()),
                  BlocProvider(create: (_) => FavoritesCubit()),
                  BlocProvider.value(value: pb),
                  BlocProvider(create: (_) => CartBloc()),
                  BlocProvider(
                    create: (_) => AuthBloc(_NoAuth())
                      ..emit(
                        const AuthState(
                          email: 'alexandra.konstantinopolskaya@example.com',
                        ),
                      ),
                  ),
                ],
                child: MaterialApp(
                  theme: buildAppTheme(),
                  locale: Locale(lang),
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
                  builder: (c, child) => MediaQuery(
                    data: MediaQuery.of(
                      c,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: entry.value(),
                ),
              ),
            );
            await t.pump(const Duration(milliseconds: 300));
            await t.pump(const Duration(seconds: 3));
            FlutterError.onError = old;
            t.takeException();
            expect(
              errors.toSet(),
              isEmpty,
              reason: 'text must fit (RTL / large text / small phone)',
            );
          },
        );
      }
    }
  }
}
