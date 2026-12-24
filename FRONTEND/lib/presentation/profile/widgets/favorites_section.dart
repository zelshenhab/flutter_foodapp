import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

import '../../cart/bloc/cart_bloc.dart';
import '../../cart/bloc/cart_event.dart';
import '../../common/widgets/animations.dart';
import '../../common/widgets/app_image.dart';
import '../../common/widgets/cart_fly.dart';
import '../../menu/bloc/menu_bloc.dart';
import '../../menu/models/menu_item.dart';

/// "Favorites" on the profile: the hearted items in a row, each one
/// addable to the cart right here. With none yet, a short hint how to add.
class FavoritesSection extends StatelessWidget {
  const FavoritesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ids = context.watch<FavoritesCubit>().state;
    List<MenuItemModel> all;
    try {
      all = context.select<MenuBloc, List<MenuItemModel>>(
        (b) => b.state.allItems,
      );
    } on ProviderNotFoundException {
      all = const [];
    }
    final items = all.where((it) => ids.contains(it.id)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 8),
          child: Row(
            children: [
              const Icon(
                Icons.favorite_rounded,
                size: 20,
                color: AppColors.accent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.favorites,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              if (items.isNotEmpty)
                Text(
                  '${items.length}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
        if (items.isEmpty)
          const _EmptyHint()
        else
          SizedBox(
            height: 212,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _FavoriteCard(item: items[i]),
            ),
          ),
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent.withValues(alpha: 0.12),
            ),
            child: const Icon(
              Icons.favorite_border_rounded,
              size: 20,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.favoritesHint,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final MenuItemModel item;
  const _FavoriteCard({required this.item});

  void _add(BuildContext context) {
    if ((item.serverId ?? int.tryParse(item.id)) == null) return;
    CartFly.fly(context, 'fav-${item.id}', item.image);
    context.read<CartBloc>().add(CartItemAdded(item, quantity: 1));
  }

  @override
  Widget build(BuildContext context) {
    final soldOut = item.soldOut;
    return SizedBox(
      width: 140,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CartFlyAnchor(
              id: 'fav-${item.id}',
              child: Opacity(
                opacity: soldOut ? 0.45 : 1,
                child: AppImage(item.image, width: 140, height: 104),
              ),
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
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            soldOut
                                ? context.l10n.soldOutToday
                                : money(item.price),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: soldOut
                                  ? AppColors.textMuted
                                  : AppColors.text,
                            ),
                          ),
                        ),
                        if (!soldOut)
                          PressableScale(
                            child: Material(
                              color: AppColors.accent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _add(context),
                                child: const SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: AppColors.background,
                                  ),
                                ),
                              ),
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
