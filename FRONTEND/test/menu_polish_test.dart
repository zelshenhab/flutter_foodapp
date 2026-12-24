// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_item_tile.dart';
import 'package:flutter_foodapp/presentation/menu/widgets/menu_search_bar.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child) => BlocProvider(
  create: (_) => FavoritesCubit(),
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

MenuItemModel _item(String id, {bool popular = false, num price = 500}) =>
    MenuItemModel(
      id: id,
      serverId: id.hashCode,
      name: 'Пахлава $id',
      price: price,
      image: '',
      categoryId: 'c',
      popular: popular,
    );

void main() {
  testWidgets('search: recent searches are kept, shown and reusable', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({
      MenuSearchBar.prefsKey: ['гнездо'],
    });
    final queries = <String>[];
    await t.pumpWidget(
      _app(
        Column(
          children: [
            MenuSearchBar(onChanged: queries.add),
            const TextField(key: ValueKey('other')),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('гнездо'), findsNothing); // only while focused

    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    expect(find.text('Вы искали'), findsOneWidget);
    expect(find.text('гнездо'), findsOneWidget);

    // Search for something, leave the field: it goes first in the list.
    await t.enterText(find.byType(TextField).first, 'пахлава');
    await t.tap(find.byKey(const ValueKey('other')));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(MenuSearchBar.prefsKey), ['пахлава', 'гнездо']);

    // Clear button empties the search.
    await t.tap(find.byType(TextField).first);
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.close_rounded));
    await t.pumpAndSettle();
    expect(queries.last, '');

    // A chip fills the search.
    await t.tap(find.text('гнездо'));
    await t.pumpAndSettle();
    expect(queries.last, 'гнездо');

    // "Clear" forgets them.
    await t.tap(find.byType(TextField).first);
    await t.enterText(find.byType(TextField).first, '');
    await t.pumpAndSettle();
    await t.tap(find.text('Очистить'));
    await t.pumpAndSettle();
    expect(find.text('Вы искали'), findsNothing);
    expect(prefs.getStringList(MenuSearchBar.prefsKey), isEmpty);
  });

  testWidgets('tile: bestseller badge and the search text marked in the name', (
    t,
  ) async {
    await t.pumpWidget(
      _app(
        ListView(
          children: [
            MenuItemTile(
              item: _item('1', popular: true),
              onAdd: () {},
              highlight: 'ПАХ',
            ),
            MenuItemTile(item: _item('2'), onAdd: () {}),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Хит'), findsOneWidget); // only the starred one

    final rich = t.widget<RichText>(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText() == 'Пахлава 1',
      ),
    );
    final marked = <String>[];
    rich.text.visitChildren((span) {
      if (span is TextSpan &&
          span.text != null &&
          span.style?.backgroundColor != null) {
        marked.add(span.text!);
      }
      return true;
    });
    expect(marked, ['Пах']);
  });
}
