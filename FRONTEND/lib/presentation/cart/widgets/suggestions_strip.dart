import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/presentation/common/widgets/cart_fly.dart';
import 'package:flutter_foodapp/presentation/menu/bloc/menu_bloc.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';

import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';

/// Horizontal row of items to add with one tap.
/// - [forEmptyCart] false: "You may also like" — drinks and small extras
///   that aren't in the cart yet.
/// - [forEmptyCart] true: the menu's popular items.
class SuggestionsStrip extends StatelessWidget {
  final String title;
  final bool forEmptyCart;

  const SuggestionsStrip({
    super.key,
    required this.title,
    this.forEmptyCart = false,
  });

  static const _max = 8;

  List<MenuItemModel> _pick(List<MenuItemModel> all, Set<int> inCart) {
    final available = all
        .where((i) => !i.soldOut && i.serverId != null && !inCart.contains(i.serverId))
        .toList();
    // The server lists popular items first, so for an empty cart keep its order.
    if (forEmptyCart) return available.take(_max).toList();

    // Otherwise: drinks first, then the cheapest extras.
    available.sort((a, b) {
      final da = a.categoryId == 'drinks' ? 0 : 1;
      final db = b.categoryId == 'drinks' ? 0 : 1;
      if (da != db) return da - db;
      return a.price.compareTo(b.price);
    });
    return available.take(_max).toList();
  }

  @override
  Widget build(BuildContext context) {
    final all = context.select<MenuBloc, List<MenuItemModel>>(
      (b) => b.state.allItems,
    );
    final inCart = context.select<CartBloc, Set<int>>(
      (b) => {
        for (final ci in b.state.items)
          if (ci.item.serverId != null) ci.item.serverId!,
      },
    );
    final items = _pick(all, inCart);
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => FadeSlideIn(
              key: ValueKey('suggest-${items[i].id}'),
              index: i,
              child: _SuggestionCard(item: items[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  final MenuItemModel item;
  const _SuggestionCard({required this.item});

  void _add(BuildContext context) {
    HapticFeedback.lightImpact();
    CartFly.fly(context, 'suggest-${item.id}', item.image);
    context.read<CartBloc>().add(CartItemAdded(item, quantity: 1));
  }

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      pressedScale: 0.96,
      onTap: () => _add(context),
      child: Container(
        width: 140,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            KeyedSubtree(
              key: CartFly.keyFor('suggest-${item.id}'),
              child: AppImage(item.image, width: 140, height: 100),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            money(item.price),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.accent,
                            ),
                          ),
                        ),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
