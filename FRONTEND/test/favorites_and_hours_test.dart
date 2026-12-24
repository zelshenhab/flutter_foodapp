// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/branches/branch_cubit.dart';
import 'package:flutter_foodapp/core/branches/restaurant_branch.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/widgets/checkout_bar.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/closed_banner.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/favorite_button.dart';
import 'package:flutter_foodapp/presentation/support/models/support_ticket.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Branch extends BranchCubit {
  _Branch(RestaurantBranch b) {
    emit(b);
  }
}

Widget _app(Widget child, {required RestaurantBranch branch}) =>
    MultiBlocProvider(
      providers: [
        BlocProvider<BranchCubit>(create: (_) => _Branch(branch)),
        BlocProvider(create: (_) => FavoritesCubit()),
        BlocProvider(create: (_) => CartBloc()),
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
        home: Scaffold(body: child),
      ),
    );

const _open = RestaurantBranch(id: 'a', name: 'A', street: 'S');
const _closed = RestaurantBranch(
  id: 'a',
  name: 'A',
  street: 'S',
  openNow: false,
  opensAt: '10:00',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('branch hours come from the server config', () {
    final b = RestaurantBranch.fromJson(const {
      'id': 'a',
      'name': 'A',
      'street': 'S',
      'openNow': false,
      'opensAt': '10:00',
    });
    expect(b.openNow, isFalse);
    expect(b.opensAt, '10:00');
    // Older servers send nothing → treated as open.
    expect(
      RestaurantBranch.fromJson(const {'id': 'a', 'name': 'A', 'street': 'S'})
          .openNow,
      isTrue,
    );
  });

  testWidgets('closed branch: banner with opening time, checkout disabled',
      (t) async {
    await t.pumpWidget(_app(
      Column(children: [const ClosedBanner(), CheckoutBar(onCheckout: () {})]),
      branch: _closed,
    ));
    await t.pumpAndSettle();
    expect(find.text('Сейчас закрыто'), findsOneWidget);
    expect(find.textContaining('Откроемся в 10:00'), findsOneWidget);
    expect(find.text('Закрыто · откроемся в 10:00'), findsOneWidget);
    final btn = t.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(btn.onPressed, isNull);
  });

  testWidgets('open branch: no banner', (t) async {
    await t.pumpWidget(_app(const ClosedBanner(), branch: _open));
    await t.pumpAndSettle();
    expect(find.text('Сейчас закрыто'), findsNothing);
  });

  testWidgets('heart toggles and is remembered', (t) async {
    await t.pumpWidget(_app(
      const FavoriteButton(itemId: 'baklava'),
      branch: _open,
    ));
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    await t.tap(find.byType(FavoriteButton));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('favorite_item_ids'), ['baklava']);

    final fresh = FavoritesCubit();
    await fresh.load();
    expect(fresh.isFavorite('baklava'), isTrue);
  });

  test('support ticket: answered + last admin time', () {
    final t = SupportTicket.fromJson(const {
      'id': 5,
      'topic': 'payment',
      'status': 'open',
      'updatedAt': '2026-12-11T10:00:00Z',
      'messages': [
        {'sender': 'user', 'message': 'Hi', 'createdAt': '2026-12-11T09:00:00Z'},
        {'sender': 'admin', 'message': 'Hello', 'createdAt': '2026-12-11T09:30:00Z'},
      ],
    });
    expect(t.last!.fromAdmin, isTrue);
    expect(t.lastAdminAt, DateTime.parse('2026-12-11T09:30:00Z').toLocal());
  });

}
