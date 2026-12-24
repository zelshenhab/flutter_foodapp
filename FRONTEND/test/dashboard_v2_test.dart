// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/app_config/app_version.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_state.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/checkout_bar.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/root/widgets/live_sync.dart';
import 'package:flutter_foodapp/presentation/root/widgets/update_required_view.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Config extends AppConfigCubit {
  _Config(AppConfig c) {
    emit(c);
  }

  @override
  Future<void> refresh() async {}
}

Widget _app(
  Widget child, {
  AppConfig config = const AppConfig(),
  CartBloc? cart,
}) => MultiBlocProvider(
  providers: [
    BlocProvider<AppConfigCubit>(create: (_) => _Config(config)),
    BlocProvider(create: (_) => BranchCubit()),
    BlocProvider(create: (_) => cart ?? CartBloc()),
    BlocProvider(create: (_) => MenuBloc()),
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
    home: child,
  ),
);

final _dish = MenuItemModel(
  id: 'i1',
  serverId: 1,
  name: 'Dish',
  price: 300,
  image: '',
  categoryId: 'c',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('isVersionBelow', () {
    test('compares numerically, part by part', () {
      expect(isVersionBelow('1.2.1', '1.2.2'), isTrue);
      expect(isVersionBelow('1.2.1', '1.10'), isTrue);
      expect(isVersionBelow('1.2', '1.2.1'), isTrue);
      expect(isVersionBelow('1.2.1', '1.2.1'), isFalse);
      expect(isVersionBelow('1.3.0', '1.2.9'), isFalse);
      expect(isVersionBelow('2', '1.9.9'), isFalse);
    });

    test('empty or unreadable minimum never blocks', () {
      expect(isVersionBelow('1.2.1', ''), isFalse);
      expect(isVersionBelow('1.2.1', 'abc'), isFalse);
      expect(isVersionBelow('1.2.1', '1.2.3.4'), isFalse);
    });

    test('kAppVersion matches pubspec.yaml', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      final v = RegExp(
        r'^version:\s*([\d.]+)',
        multiLine: true,
      ).firstMatch(pubspec)!.group(1);
      expect(kAppVersion, v);
    });
  });

  group('AppConfig v2 fields', () {
    test('parses min order, min version and broadcast; round-trips', () {
      final c = AppConfig.fromJson({
        'minOrder': 500,
        'minAppVersion': '1.3.0',
        'broadcast': {'id': 4, 'title': 'Новинка', 'body': 'Попробуйте!'},
      });
      expect(c.minOrder, 500);
      expect(c.minAppVersion, '1.3.0');
      expect(
        c.broadcast,
        const Broadcast(id: 4, title: 'Новинка', body: 'Попробуйте!'),
      );
      expect(AppConfig.fromJson(c.toJson()), c);
    });

    test('older servers / empty message → defaults', () {
      final c = AppConfig.fromJson({
        'broadcast': {'id': 0, 'title': '', 'body': ''},
      });
      expect(c.minOrder, 0);
      expect(c.minAppVersion, '');
      expect(c.broadcast, isNull);
    });
  });

  testWidgets('old version → update screen instead of the app', (t) async {
    await t.pumpWidget(
      _app(
        const LiveSync(appVersion: '1.2.1', child: Text('APP')),
        config: const AppConfig(minAppVersion: '1.3'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(UpdateRequiredView), findsOneWidget);
    expect(find.text('Обновите приложение'), findsOneWidget);
    expect(find.text('APP'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('current version → the app', (t) async {
    await t.pumpWidget(
      _app(
        const LiveSync(appVersion: '1.3.0', child: Text('APP')),
        config: const AppConfig(minAppVersion: '1.3'),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('APP'), findsOneWidget);
    expect(find.byType(UpdateRequiredView), findsNothing);
  });

  testWidgets('message to all customers shows once', (t) async {
    const config = AppConfig(
      broadcast: Broadcast(id: 7, title: 'Новинка', body: 'Попробуйте торт'),
    );
    await t.pumpWidget(
      _app(const LiveSync(child: Text('APP')), config: config),
    );
    await t.pumpAndSettle();
    expect(find.text('Новинка'), findsOneWidget);
    expect(find.text('Попробуйте торт'), findsOneWidget);
    await t.tap(find.text('Понятно'));
    await t.pumpAndSettle();
    expect(find.text('Новинка'), findsNothing);

    // Next launch: already seen.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      _app(const LiveSync(child: Text('APP')), config: config),
    );
    await t.pumpAndSettle();
    expect(find.text('Новинка'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('below minimum order: checkout disabled with what is missing', (
    t,
  ) async {
    final cart = CartBloc();
    cart.emit(
      CartState(
        items: [CartItem(item: _dish, qty: 1)],
        subtotal: 300,
        total: 300,
      ),
    );
    await t.pumpWidget(
      _app(
        Scaffold(bottomNavigationBar: CheckoutBar(onCheckout: () {})),
        config: const AppConfig(minOrder: 500),
        cart: cart,
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Минимальный заказ 500 ₽'), findsOneWidget);
    expect(find.textContaining('200 ₽'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);

    cart.emit(
      CartState(
        items: [CartItem(item: _dish, qty: 2)],
        subtotal: 600,
        total: 600,
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('Минимальный заказ'), findsNothing);
    expect(
      t.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
      isNotNull,
    );
    expect(t.takeException(), isNull);
  });
}
