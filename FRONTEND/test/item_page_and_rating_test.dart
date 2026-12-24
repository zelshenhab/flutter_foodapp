import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/rate_app.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/item_details_sheet.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeReview implements InAppReview {
  int requests = 0;
  @override
  Future<bool> isAvailable() async => true;
  @override
  Future<void> requestReview() async => requests++;
  @override
  Future<void> openStoreListing({String? appStoreId, String? microsoftStoreId}) async {}
}

MenuItemModel _item({bool soldOut = false}) => MenuItemModel(
      id: 'baklava',
      serverId: 1,
      name: 'Пахлава с фисташкой',
      price: 690,
      image: '',
      categoryId: 'b',
      description: 'Ассорти из пахлавы с фисташкой и мёдом',
      soldOut: soldOut,
    );

Future<void> _openSheet(WidgetTester t, MenuItemModel item) async {
  await t.pumpWidget(MaterialApp(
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
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => showItemDetails(context, item: item),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('item page: full description, quantity, add returns qty', (t) async {
    t.view.physicalSize = const Size(360, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    int? picked;
    await t.pumpWidget(MaterialApp(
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
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => picked = await showItemDetails(context, item: _item(), inCart: 2),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(find.text('Ассорти из пахлавы с фисташкой и мёдом'), findsOneWidget);
    expect(find.text('Уже в корзине: 2'), findsOneWidget);
    expect(find.text('В корзину · 690 ₽'), findsOneWidget);

    await t.tap(find.byIcon(Icons.add_rounded));
    await t.pumpAndSettle();
    expect(find.text('В корзину · 1 380 ₽'), findsOneWidget);

    await t.tap(find.text('В корзину · 1 380 ₽'));
    await t.pumpAndSettle();
    expect(picked, 2);
    expect(t.takeException(), isNull);
  });

  testWidgets('item page: unavailable item cannot be added', (t) async {
    await _openSheet(t, _item(soldOut: true));
    expect(find.text('Сейчас этой позиции нет. Загляните позже!'), findsOneWidget);
    expect(find.textContaining('В корзину'), findsNothing);
  });

  test('rating is requested after the 3rd and 8th paid order only', () async {
    SharedPreferences.setMockInitialValues({});
    final review = _FakeReview();
    final asked = <int>[];
    for (var id = 1; id <= 10; id++) {
      if (await RateApp.onOrderPaid(id, review: review)) asked.add(id);
      // The same order shown again is not counted twice.
      await RateApp.onOrderPaid(id, review: review);
    }
    expect(asked, [3, 8]);
    expect(review.requests, 2);
  });
}
