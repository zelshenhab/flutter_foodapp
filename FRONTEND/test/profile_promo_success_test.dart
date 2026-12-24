// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/loyalty_rules.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_state.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_success_page.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/favorites_section.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_bloc.dart';
import 'package:flutter_foodapp/presentation/promos/bloc/promos_state.dart';
import 'package:flutter_foodapp/presentation/promos/models/promo.dart';
import 'package:flutter_foodapp/presentation/promos/pages/promotions_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Branch extends BranchCubit {
  _Branch(RestaurantBranch b) {
    emit(b);
  }
}

class _Config extends AppConfigCubit {
  _Config(AppConfig c) {
    emit(c);
  }
}

Widget _app(Widget home, {List<BlocProvider> extra = const []}) =>
    MultiBlocProvider(
      providers: [
        BlocProvider<AppConfigCubit>(create: (_) => _Config(const AppConfig())),
        BlocProvider<BranchCubit>(
          create: (_) => _Branch(
            const RestaurantBranch(
              id: 'art',
              name: 'ТЦ АРТ Центр',
              street: 'ул. Николая Ершова 62',
              phone: '+7 987 291-33-66',
            ),
          ),
        ),
        BlocProvider(create: (_) => FavoritesCubit()),
        BlocProvider(create: (_) => CartBloc()),
        ...extra,
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ru')],
        home: home,
      ),
    );

final _dish = MenuItemModel(
  id: 'k1',
  serverId: 1,
  name: 'Кунафа с фисташкой',
  price: 450,
  image: '',
  categoryId: 'c',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LoyaltyRules.debugSetPointsPerThousand(50);
  });

  testWidgets('success: one clear message, branch, map and call', (t) async {
    await t.pumpWidget(
      _app(const PaymentSuccessPage(orderId: 100234, total: 450)),
    );
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Уже готов — приходите забирать'), findsOneWidget);
    expect(find.text('ТЦ АРТ Центр'), findsOneWidget);
    expect(find.text('ул. Николая Ершова 62'), findsOneWidget);
    expect(find.text('Открыть на карте'), findsOneWidget);
    expect(find.byTooltip('Позвонить в филиал'), findsOneWidget);
    expect(find.textContaining('№100234'), findsWidgets);
    // No promise of a notification the app can't send.
    expect(find.textContaining('Сообщим'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('promo without description still says what it gives', (t) async {
    await t.pumpWidget(
      _app(
        PromotionsPage(
          debugBloc: PromosBloc()
            ..emit(
              PromosState(
                promos: [
                  const Promo(
                    id: '1',
                    title: 'Выходные',
                    description: '',
                    type: PromoType.fixed,
                    amount: 500,
                    code: 'WEEKEND',
                  ),
                  Promo(
                    id: '2',
                    title: 'Новым клиентам',
                    description: 'На любой заказ',
                    type: PromoType.percent,
                    amount: 15,
                    code: 'NEW15',
                    validTo: DateTime.now().add(const Duration(days: 1)),
                    firstOrderOnly: true,
                  ),
                ],
              ),
            ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Скидка 500 ₽ на весь заказ'), findsOneWidget);
    expect(find.text('Только на первый заказ'), findsOneWidget);
    expect(find.text('Скоро закончится'), findsOneWidget);
    expect(find.textContaining('До '), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('favorites: hint when empty, cards when hearted', (t) async {
    final menu = MenuBloc()..emit(MenuState(items: [_dish], allItems: [_dish]));
    await t.pumpWidget(
      _app(
        const Scaffold(body: FavoritesSection()),
        extra: [BlocProvider<MenuBloc>.value(value: menu)],
      ),
    );
    await t.pump();
    expect(find.textContaining('Нажмите ♡'), findsOneWidget);

    final ctx = t.element(find.byType(FavoritesSection));
    await ctx.read<FavoritesCubit>().toggle('k1');
    await t.pump();
    expect(find.textContaining('Нажмите ♡'), findsNothing);
    expect(find.text('Кунафа с фисташкой'), findsOneWidget);
    expect(find.text('450 ₽'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
