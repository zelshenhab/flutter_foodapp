import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/presentation/common/widgets/cart_fly.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _screen() => Column(
  children: [
    const CartFlyAnchor(id: 'menu-1', child: SizedBox(width: 40, height: 40)),
    const CartFlyAnchor(
      id: CartFly.barId,
      child: SizedBox(width: 200, height: 60),
    ),
  ],
);

void main() {
  // Signing in replaces the guest home with a new one; during the switch
  // both are on screen with the same anchors. This used to throw
  // "Duplicate GlobalKey detected in widget tree".
  testWidgets('same anchors on screen twice: no crash, flight still runs', (
    t,
  ) async {
    late BuildContext ctx;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return Row(
                children: [
                  Expanded(child: _screen()),
                  Expanded(child: _screen()),
                ],
              );
            },
          ),
        ),
      ),
    );
    expect(t.takeException(), isNull);

    CartFly.fly(ctx, 'menu-1', '');
    await t.pump();
    final overlayChildren = find.byType(CartFlyAnchor);
    expect(overlayChildren, findsNWidgets(4));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);

    // Back to one screen: the removed anchors are forgotten.
    await t.pumpWidget(MaterialApp(home: Scaffold(body: _screen())));
    CartFly.fly(t.element(find.byType(Column)), 'menu-1', '');
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  });
}
