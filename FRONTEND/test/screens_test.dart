import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/payments/pages/payment_success_page.dart';
import 'package:flutter_foodapp/presentation/profile/bloc/profile_bloc.dart';
import 'package:flutter_foodapp/presentation/profile/models/user_profile.dart';
import 'package:flutter_foodapp/presentation/profile/widgets/profile_header.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib_admin/data/admin_api_client.dart';
import '../lib_admin/data/repos/analytics_repo.dart';
import '../lib_admin/presentation/common/admin_theme.dart';
import '../lib_admin/presentation/dashboard/bloc/analytics_bloc.dart';
import '../lib_admin/presentation/dashboard/bloc/analytics_event.dart';
import '../lib_admin/presentation/dashboard/pages/analytics_page.dart';

class _FakeRepo extends AnalyticsRepo {
  _FakeRepo() : super(AdminApiClient(baseUrl: 'http://x'));
  final calls = <DateTime?>[];

  @override
  Future<List<dynamic>> dailyRevenue({DateTime? from, DateTime? to}) async {
    calls.add(from);
    return [
      for (var i = 1; i <= 20; i++)
        {'date': '2026-11-${i.toString().padLeft(2, '0')}', 'total': i * 1000},
    ];
  }

  @override
  Future<Map<String, dynamic>> ordersByStatus({DateTime? from, DateTime? to}) async =>
      {'pending': 3, 'preparing': 2, 'ready': 1, 'delivering': 0, 'completed': 10, 'cancelled': 1};

  @override
  Future<List<dynamic>> bestSelling({DateTime? from, DateTime? to}) async => [
        {'title': 'Пахлава ассорти с очень длинным названием', 'qty': 40, 'total': 50000},
        {'title': 'Кюнефе', 'qty': 12, 'total': 9000},
      ];

  @override
  Future<Map<String, dynamic>> summary({DateTime? from, DateTime? to}) async =>
      {'totalRevenue': 125000, 'totalOrders': 17, 'avgOrderValue': 7352.9, 'activeUsers': 9};
}

Widget _l10nApp(Widget home, {ThemeData? theme}) => MaterialApp(
      theme: theme ?? buildAppTheme(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ru')],
      home: home,
    );

void main() {
  for (final width in [420.0, 800.0, 1400.0]) {
    testWidgets('admin dashboard renders at ${width}px and switches period',
        (t) async {
      t.view.physicalSize = Size(width, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);

      final repo = _FakeRepo();
      final bloc = AnalyticsBloc(repo);
      addTearDown(bloc.close);

      await t.pumpWidget(MaterialApp(
        theme: buildAdminTheme(),
        home: Scaffold(
          body: BlocProvider.value(value: bloc, child: const AnalyticsPage()),
        ),
      ));
      await t.pumpAndSettle();

      expect(find.text('Обзор'), findsOneWidget);
      expect(find.text('Готовы к выдаче'), findsOneWidget); // "ready" counted
      expect(find.textContaining('Кюнефе'), findsOneWidget);
      expect(repo.calls.last, isNotNull); // "today" sends a from-date

      await t.ensureVisible(find.text('Всё время'));
      await t.pumpAndSettle();
      await t.tap(find.text('Всё время'));
      await t.pumpAndSettle();
      expect(bloc.state.period, AnalyticsPeriod.all);
      expect(repo.calls.last, isNull);
      expect(t.takeException(), isNull);

      // stop the 30s refresh timer
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('payment success: check animates, buttons visible', (t) async {
    await t.pumpWidget(_l10nApp(
      const PaymentSuccessPage(orderId: 1234, total: 2500),
    ));
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpAndSettle();
    expect(find.text('Заказ №1234'), findsOneWidget);
    expect(find.text('Отследить заказ'), findsOneWidget);
    expect(find.text('Вернуться в меню'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('profile header shows initials', (t) async {
    await t.pumpWidget(_l10nApp(
      BlocProvider(
        create: (_) => ProfileBloc(),
        child: Scaffold(
          body: ProfileHeader(
            profile: UserProfile(
              name: 'Иван Петров',
              email: 'ivan@example.com',
              address: '',
              notifications: true,
              languageCode: 'ru',
            ),
            onEdit: () {},
            onViewPromos: () {},
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    expect(find.text('ИП'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('initials fallbacks', () {
    expect(ProfileHeader.initials('-', 'zed@x.com'), 'Z');
    expect(ProfileHeader.initials('', null), '?');
    expect(ProfileHeader.initials('Anna', null), 'A');
  });
}
