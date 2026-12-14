import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';
import 'package:flutter_foodapp/repos/cart_repository.dart';
import 'package:flutter_test/flutter_test.dart';

/// Server cart kept in memory; counts the requests the bloc makes.
class _FakeRepo extends CartRepository {
  final Map<int, int> qty = {};
  int posts = 0, patches = 0, gets = 0;
  bool failNext = false;

  Map<String, dynamic> _cart() => {
    'items': [
      for (final e in qty.entries)
        {
          'id': 'i${e.key}',
          'menuItemId': e.key,
          'title': 'Dish ${e.key}',
          'unitPrice': 100,
          'quantity': e.value,
        },
    ],
    'subtotal': qty.values.fold<int>(0, (s, q) => s + q * 100),
    'discount': 0,
    'total': qty.values.fold<int>(0, (s, q) => s + q * 100),
  };

  void _maybeFail() {
    if (failNext) {
      failNext = false;
      throw Exception('offline');
    }
  }

  @override
  Future<Map<String, dynamic>> getCart() async {
    gets++;
    return _cart();
  }

  @override
  Future<Map<String, dynamic>?> addItem({
    required int itemId,
    int quantity = 1,
    List<int>? optionIds,
  }) async {
    posts++;
    _maybeFail();
    qty[itemId] = (qty[itemId] ?? 0) + quantity;
    return _cart();
  }

  @override
  Future<Map<String, dynamic>?> updateQuantity({
    required int itemId,
    required int quantity,
  }) async {
    patches++;
    _maybeFail();
    if (quantity <= 0) {
      qty.remove(itemId);
    } else {
      qty[itemId] = quantity;
    }
    return _cart();
  }
}

MenuItemModel _dish(int id) => MenuItemModel(
  id: 'i$id',
  serverId: id,
  name: 'Dish $id',
  price: 100,
  image: '',
  categoryId: 'c',
);

Future<void> _settle() => Future<void>.delayed(
  CartBloc.flushDelay + const Duration(milliseconds: 100),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({'auth_token': 't'}));

  test('fast taps show at once and go out as one request', () async {
    final repo = _FakeRepo();
    final bloc = CartBloc(repo: repo);

    bloc.add(CartItemAdded(_dish(1)));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.items.single.qty, 1); // on screen before any request

    bloc
      ..add(const CartItemQtyIncreased('i1'))
      ..add(const CartItemQtyIncreased('i1'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.items.single.qty, 3);
    expect(repo.posts + repo.patches, 0);

    await _settle();
    expect(repo.posts, 1);
    expect(repo.qty[1], 3);
    expect(repo.gets, 0, reason: 'the reply already carries the cart');
    expect(bloc.state.total, 300);

    // Next taps change an item the server has → absolute quantity (PATCH).
    bloc
      ..add(const CartItemQtyDecreased('i1'))
      ..add(const CartItemQtyDecreased('i1'));
    await _settle();
    expect(repo.patches, 1);
    expect(repo.qty[1], 1);

    bloc.add(const CartItemRemoved('i1'));
    await _settle();
    expect(repo.qty.containsKey(1), isFalse);
    expect(bloc.state.items, isEmpty);
    await bloc.close();
  });

  test('a failed request shows an error and reloads the real cart', () async {
    final repo = _FakeRepo()
      ..qty[2] = 1
      ..failNext = true;
    final bloc = CartBloc(repo: repo);

    final errors = <String>[];
    final sub = bloc.stream.listen((s) {
      if (s.error != null) errors.add(s.error!);
    });

    bloc.add(CartItemAdded(_dish(2)));
    await _settle();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(errors, isNotEmpty);
    expect(repo.gets, 1, reason: 'reloaded from the server');
    expect(bloc.state.items.single.qty, 1);
    await sub.cancel();
    await bloc.close();
  });
}
