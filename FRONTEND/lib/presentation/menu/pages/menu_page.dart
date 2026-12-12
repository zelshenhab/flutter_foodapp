import 'package:flutter_foodapp/core/favorites_cubit.dart';
import '../widgets/closed_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/auth/auth_session.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_toast.dart';
import 'package:flutter_foodapp/presentation/common/widgets/status_view.dart';
import 'package:flutter_foodapp/presentation/common/widgets/login_required_dialog.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_bloc.dart';
import 'package:flutter_foodapp/presentation/cart/bloc/cart_event.dart';
import 'package:flutter_foodapp/presentation/cart/models/cart_item.dart';
import 'package:flutter_foodapp/presentation/common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/cart_fly.dart';
import 'package:flutter_foodapp/presentation/menu/models/menu_item.dart';

// BLoC المنيو
import '../bloc/menu_bloc.dart';
import '../bloc/menu_event.dart';
import '../bloc/menu_state.dart';

// Widgets
import '../widgets/menu_header.dart';
import '../widgets/menu_search_bar.dart';
import '../widgets/menu_banner_carousel.dart';
import '../widgets/floating_cart_bar.dart';
import '../widgets/category_icon_strip.dart';
import '../models/category.dart';
import '../widgets/menu_item_tile.dart';
import '../widgets/item_details_sheet.dart';
import '../../common/widgets/gold_refresh.dart';

// للربط مع السلة

class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<FavoritesCubit, Set<String>>(
      listener: (context, ids) =>
          context.read<MenuBloc>().add(MenuFavoritesChanged(ids)),
      child: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            GoldRefresh(
              onRefresh: () async {
                final bloc = context.read<MenuBloc>()..add(MenuRefreshed());
                // Keep the spinner until the reload actually finishes.
                await bloc.stream
                    .firstWhere((s) => !s.loading)
                    .timeout(
                      const Duration(seconds: 30),
                      onTimeout: () => bloc.state,
                    );
              },
              child: BlocConsumer<MenuBloc, MenuState>(
                // Refresh failed but the menu is still on screen → just a toast.
                listenWhen: (p, c) => p.error != c.error && c.error != null,
                listener: (context, state) {
                  if (state.items.isNotEmpty || state.categories.isNotEmpty) {
                    AppToast.error(context, state.error!);
                  }
                },
                builder: (context, state) {
                  final iconMap = <String, String>{
                    /* 'shawarma': 'assets/images/Chicken-Shawarma-8.jpg',
                'box': 'assets/images/Chicken-Shawarma-8.jpg',
                'roll': 'assets/images/Chicken-Shawarma-8.jpg',
                'eurobox': 'assets/images/Chicken-Shawarma-8.jpg',
                'pizza': 'assets/images/Chicken-Shawarma-8.jpg',
                'salads': 'assets/images/Chicken-Shawarma-8.jpg',
                'main': 'assets/images/Chicken-Shawarma-8.jpg',
                'breakfast': 'assets/images/Chicken-Shawarma-8.jpg',
                'sauces': 'assets/images/Chicken-Shawarma-8.jpg',*/
                    'bakhlava-box': 'assets/images/baklava-walnut-assorted.jpg',
                    'bakhlava-vec': 'assets/images/baklava-walnut-assorted.jpg',
                    'cookies': 'assets/images/arabic-cookies.jpg',
                    'assorted-sweets':
                        'assets/images/assorted-gnezdo-12pcs.jpg',
                    'gift-boxes': 'assets/images/gift-box-walnut-900g.jpg',
                    'gnezdo': 'assets/images/gnezdo-nuts.jpg',
                    'shabiyat': 'assets/images/shabiyat.jpg',
                    'kataifi': 'assets/images/kataifi-pistachio.jpg',
                    'triangles-rolls': 'assets/images/mini-triangle-walnut.jpg',
                    'luxury-arabic-sweets':
                        'assets/images/luxury-arabic-sweets.jpg',
                  };
                  // Any category without a picked picture (e.g. one the admin just
                  // created, or drinks) shows the photo of its first item.
                  for (final c in state.categories) {
                    if (iconMap.containsKey(c.id)) continue;
                    for (final it in state.allItems) {
                      if (it.categoryId == c.id && it.image.trim().isNotEmpty) {
                        iconMap[c.id] = it.image;
                        break;
                      }
                    }
                  }

                  if (state.loading && state.items.isEmpty) {
                    return const _MenuLoadingSliver();
                  }

                  final l10n = context.l10n;
                  final favorites = context.watch<FavoritesCubit>().state;

                  if (state.error != null &&
                      state.items.isEmpty &&
                      state.categories.isEmpty) {
                    return CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: StatusView.error(
                            message: state.error!,
                            actionLabel: l10n.retry,
                            onAction: () =>
                                context.read<MenuBloc>().add(MenuStarted()),
                          ),
                        ),
                      ],
                    );
                  }

                  final cartHasItems = context.select<CartBloc, bool>(
                    (b) => b.state.items.isNotEmpty,
                  );

                  return CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    // Scrolling the menu closes the search keyboard.
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      const SliverToBoxAdapter(child: MenuHeader()),
                      // Only "closed" stays its own card: it changes what the
                      // customer can do. Everything else is in the carousel.
                      const SliverToBoxAdapter(child: ClosedBanner()),
                      SliverToBoxAdapter(
                        child: MenuSearchBar(
                          onChanged: (q) {
                            context.read<MenuBloc>().add(MenuSearchChanged(q));
                          },
                        ),
                      ),
                      const SliverToBoxAdapter(child: MenuBannerCarousel()),

                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        sliver: SliverToBoxAdapter(
                          child: Text(
                            l10n.categories,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                      if (state.categories.isNotEmpty)
                        SliverToBoxAdapter(
                          child: CategoryIconStrip(
                            categories: [
                              // "Favorites" first once something is hearted
                              // (kept while it's open, even if emptied).
                              if (favorites.isNotEmpty ||
                                  state.selectedCategoryId ==
                                      FavoritesCubit.categoryId)
                                Category(
                                  id: FavoritesCubit.categoryId,
                                  title: l10n.favorites,
                                ),
                              ...state.categories,
                            ],
                            iconByCategoryId: const {
                              FavoritesCubit.categoryId: Icons.favorite_rounded,
                            },
                            selectedId: state.selectedCategoryId,
                            iconAssetByCategoryId: iconMap,
                            subtitleByCategoryId: {
                              'bakhlava-box': context.l10n.unitBox,
                              'bakhlava-vec': context.l10n.unitWeight,
                            },
                            onSelected: (id) => context.read<MenuBloc>().add(
                              MenuCategorySelected(id),
                            ),
                          ),
                        ),

                      const SliverToBoxAdapter(child: SizedBox(height: 8)),
                      const SliverToBoxAdapter(
                        child: Divider(height: 1, color: AppColors.border),
                      ),

                      if (state.items.isEmpty && !state.loading)
                        SliverToBoxAdapter(
                          child:
                              state.selectedCategoryId ==
                                      FavoritesCubit.categoryId &&
                                  state.searchQuery.isEmpty
                              ? StatusView(
                                  icon: Icons.favorite_border_rounded,
                                  message: l10n.noFavorites,
                                )
                              : StatusView(
                                  icon: Icons.search_off_rounded,
                                  message: l10n.nothingFound,
                                ),
                        ),

                      SliverPadding(
                        padding: const EdgeInsets.all(12),
                        sliver: SliverList.separated(
                          itemBuilder: (context, i) {
                            final item = state.items[i];
                            final menuServerId =
                                item.serverId ?? int.tryParse(item.id);
                            return FadeSlideIn(
                              // Category in the key → a new category's items
                              // come in one after another.
                              key: ValueKey(
                                'menu-${state.selectedCategoryId}-${item.id}',
                              ),
                              index: i,
                              child: _CartAwareMenuTile(
                                item: item,
                                highlight: state.searchQuery,
                                menuServerId: menuServerId,
                                onAdd: () => _addToCart(context, item),
                                onOpen: (inCart) async {
                                  final qty = await showItemDetails(
                                    context,
                                    item: item,
                                    inCart: inCart,
                                    heroTag: itemHeroTag(item),
                                  );
                                  if (qty != null && context.mounted) {
                                    await _addToCart(context, item, qty: qty);
                                  }
                                },
                              ),
                            );
                          },
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemCount: state.items.length,
                        ),
                      ),

                      // (Pull-to-refresh shows its own spinner at the top.)
                      // Room under the last item for the floating cart bar.
                      SliverToBoxAdapter(
                        child: AnimatedSize(
                          duration: Motion.normal,
                          child: SizedBox(
                            height: cartHasItems
                                ? FloatingCartBar.reservedHeight
                                : 24,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: FloatingCartBar(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Adds [qty] of [item] to the cart (asks guests to sign in first) and plays
/// the fly-to-cart animation from the item's photo.
Future<void> _addToCart(
  BuildContext context,
  MenuItemModel item, {
  int qty = 1,
}) async {
  if (!await AuthSession.isLoggedIn()) {
    if (!context.mounted) return;
    await showLoginRequiredDialog(
      context,
      message: context.l10n.loginRequiredAddToCart,
    );
    return;
  }
  if ((item.serverId ?? int.tryParse(item.id)) == null) {
    if (!context.mounted) return;
    AppToast.error(context, context.l10n.itemUnavailable(item.id));
    return;
  }
  if (!context.mounted) return;
  CartFly.fly(context, 'menu-${item.id}', item.image);
  context.read<CartBloc>().add(CartItemAdded(item, quantity: qty));
}

// ====== Skeleton أثناء التحميل ======
class _MenuLoadingSliver extends StatelessWidget {
  const _MenuLoadingSliver();

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
      ),
    );

    Widget box(double w, double h, {double r = 12}) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(r),
      ),
    );

    // Same layout as the real menu (header, search, promo, categories, items)
    // so nothing jumps when the content arrives.
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: AppShimmer(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            bar(110, 12),
                            const SizedBox(height: 10),
                            bar(200, 18),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      box(110, 36, r: 14),
                    ],
                  ),
                  const SizedBox(height: 18),
                  box(double.infinity, 48, r: 16),
                  const SizedBox(height: 12),
                  box(double.infinity, 104, r: 20),
                  const SizedBox(height: 14),
                  box(double.infinity, CategoryIconStrip.height, r: 16),
                  const SizedBox(height: 18),
                  bar(90, 14),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 5,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, __) => box(88, 96, r: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList.builder(
            itemCount: 6,
            itemBuilder: (_, __) => Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              // Shimmer runs over the placeholder shapes only.
              child: AppShimmer(
                child: LayoutBuilder(
                  builder: (_, c) {
                    final size = MenuItemTile.photoSize(c.maxWidth);
                    return Row(
                      children: [
                        box(size, size),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: size,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    bar(double.infinity, 14),
                                    const SizedBox(height: 8),
                                    bar(120, 10),
                                  ],
                                ),
                                Row(
                                  children: [
                                    bar(64, 14),
                                    const Spacer(),
                                    box(38, 38, r: 19),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Menu tile that knows how many of this item are already in the cart, so the
/// "+" button can turn into a "− n +" stepper.
class _CartAwareMenuTile extends StatelessWidget {
  final MenuItemModel item;
  final int? menuServerId;
  final VoidCallback onAdd;
  final String highlight;

  /// Opens the item page; gets how many are already in the cart.
  final ValueChanged<int> onOpen;

  const _CartAwareMenuTile({
    required this.item,
    required this.menuServerId,
    required this.onAdd,
    required this.onOpen,
    this.highlight = '',
  });

  @override
  Widget build(BuildContext context) {
    final line = context.select<CartBloc, CartItem?>((b) {
      if (menuServerId == null) return null;
      for (final ci in b.state.items) {
        if (ci.item.serverId == menuServerId) return ci;
      }
      return null;
    });

    return MenuItemTile(
      item: item,
      heroTag: itemHeroTag(item),
      highlight: highlight,
      onAdd: onAdd,
      onTap: () => onOpen(line?.qty ?? 0),
      quantity: line?.qty ?? 0,
      onIncrease: line == null
          ? null
          : () => context.read<CartBloc>().add(
              CartItemQtyIncreased(line.item.id),
            ),
      onDecrease: line == null
          ? null
          : () => context.read<CartBloc>().add(
              CartItemQtyDecreased(line.item.id),
            ),
    );
  }
}
