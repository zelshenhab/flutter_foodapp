import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/app_config/app_config_cubit.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_banner_carousel.dart';
import 'package:flutter_foodapp/presentation/root/widgets/maintenance_view.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(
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

class _FixedConfig extends AppConfigCubit {
  _FixedConfig(AppConfig c) {
    emit(c);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppConfig.fromJson', () {
    test('reads the dashboard config, branches use the code as id', () {
      final c = AppConfig.fromJson({
        'maintenanceMode': true,
        'maintenanceMessage': 'Скоро вернёмся',
        'announcement': '−10%',
        'supportEmail': 'help@x.ru',
        'supportPhone': '',
        'branches': [
          {'id': 'new_mall', 'name': 'ТЦ Новый', 'street': 'ул. 1', 'city': null, 'hours': '10–22'},
        ],
      });
      expect(c.maintenanceMode, isTrue);
      expect(c.announcement, '−10%');
      expect(c.supportEmail, 'help@x.ru');
      expect(c.supportPhone, AppConfig.defaultSupportPhone, reason: 'empty → default');
      expect(c.branches.single.id, 'new_mall');
      expect(c.branches.single.city, 'Казань');
      expect(c.branches.single.hours, '10–22');
    });

    test('no branches from the server → built-in list', () {
      expect(AppConfig.fromJson({}).branches, RestaurantBranch.defaults);
    });

    test('round-trips through the offline cache', () {
      final c = AppConfig.fromJson({
        'announcement': 'hi',
        'branches': [
          {'id': 'a', 'name': 'A', 'street': 'S'},
        ],
      });
      expect(AppConfig.fromJson(c.toJson()), c);
    });
  });

  group('BranchCubit', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('keeps the chosen branch when the list is updated', () async {
      final cubit = BranchCubit();
      await cubit.select('art_center');
      cubit.setBranches(const [
        RestaurantBranch(id: 'x', name: 'X', street: 's'),
        RestaurantBranch(id: 'art_center', name: 'ТЦ АРТ Центр (новое имя)', street: 'ул. 62'),
      ]);
      expect(cubit.state.id, 'art_center');
      expect(cubit.state.name, 'ТЦ АРТ Центр (новое имя)');
    });

    test('a removed branch falls back to the first one', () async {
      final cubit = BranchCubit();
      await cubit.select('vesna_mall');
      cubit.setBranches(const [RestaurantBranch(id: 'x', name: 'X', street: 's')]);
      expect(cubit.state.id, 'x');
      expect(cubit.branches.length, 1);
    });
  });

  testWidgets('AppImage: missing asset shows a placeholder, not an error', (tester) async {
    await tester.pumpWidget(_wrap(const AppImage('assets/images/does-not-exist.jpg', width: 60, height: 60)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.bakery_dining_rounded), findsOneWidget);
  });

  testWidgets('AppImage: empty source shows a placeholder', (tester) async {
    await tester.pumpWidget(_wrap(const AppImage('', width: 60, height: 60)));
    expect(find.byIcon(Icons.bakery_dining_rounded), findsOneWidget);
  });

  testWidgets('Announcement banner appears only when set', (tester) async {
    await tester.pumpWidget(_wrap(BlocProvider<AppConfigCubit>(
      create: (_) => _FixedConfig(const AppConfig(announcement: 'Скидка 10% до воскресенья')),
      child: const MenuBannerCarousel(debugIsGuest: false),
    )));
    // First slide of the carousel.
    expect(find.text('Скидка 10% до воскресенья'), findsOneWidget);

    await tester.pumpWidget(_wrap(BlocProvider<AppConfigCubit>(
      key: const ValueKey('empty'),
      create: (_) => _FixedConfig(const AppConfig()),
      child: const MenuBannerCarousel(debugIsGuest: false),
    )));
    expect(find.byIcon(Icons.campaign_rounded, skipOffstage: false), findsNothing);
  });

  testWidgets('Maintenance view shows the admin message, or a default', (tester) async {
    await tester.pumpWidget(_wrap(MaintenanceView(message: 'Обновляем меню', onRetry: () async {})));
    await tester.pumpAndSettle();
    expect(find.text('Обновляем меню'), findsOneWidget);

    await tester.pumpWidget(_wrap(MaintenanceView(message: '', onRetry: () async {})));
    await tester.pumpAndSettle();
    expect(find.textContaining('обновляем приложение'), findsOneWidget);
  });
}
