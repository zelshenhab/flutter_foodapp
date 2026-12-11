import 'favorite_button.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

import '../../common/widgets/animations.dart';
import '../../common/widgets/cart_fly.dart';
import '../models/menu_item.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

class MenuItemTile extends StatelessWidget {
  final MenuItemModel item;
  final VoidCallback onAdd;
  final VoidCallback? onTap;

  /// How many of this item are already in the cart (0 = show "+" button).
  final int quantity;
  final VoidCallback? onIncrease;
  final VoidCallback? onDecrease;

  /// When set, the photo flies into the item page (Hero). Only one tile per
  /// screen may use a given tag.
  final String? heroTag;

  const MenuItemTile({
    super.key,
    required this.item,
    required this.onAdd,
    this.onTap,
    this.quantity = 0,
    this.onIncrease,
    this.onDecrease,
    this.heroTag,
  });

  Widget _withHero(Widget photo) =>
      heroTag == null ? photo : Hero(tag: heroTag!, child: photo);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    final inCart = quantity > 0;
    final soldOut = item.soldOut;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: PressableScale(
        enabled: onTap != null,
        pressedScale: 0.98,
        child: AnimatedContainer(
          duration: Motion.normal,
          curve: Motion.curve,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              // Item already in the cart → subtle gold outline.
              color: inCart
                  ? AppColors.accent.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Material(
            color: AppColors.card,
            borderRadius: radius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final double imageSize = w >= 380
                        ? 72
                        : (w >= 330 ? 64 : 56);

                    return Row(
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            KeyedSubtree(
                              // Start point of the "fly to cart" animation.
                              key: CartFly.keyFor('menu-${item.id}'),
                              child: _withHero(
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: soldOut
                                      ? _UnavailableImage(
                                          image: item.image,
                                          size: imageSize,
                                        )
                                      : AppImage(
                                          item.image,
                                          width: imageSize,
                                          height: imageSize,
                                        ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: -10,
                              start: -10,
                              child: FavoriteButton(itemId: item.id, size: 24),
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: soldOut ? AppColors.textMuted : null,
                                ),
                              ),
                              if (item.description != null &&
                                  item.description!.trim().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    item.description!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Text(
                                money(item.price),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: soldOut
                                      ? AppColors.textMuted
                                      : AppColors.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // "+" morphs into a "− n +" stepper once in the cart.
                        SafeSwitcher(
                          duration: Motion.normal,
                          switchInCurve: Motion.curve,
                          switchOutCurve: Curves.easeIn,
                          transitionBuilder: (child, anim) => FadeTransition(
                            opacity: anim,
                            child: ScaleTransition(
                              scale: Tween<double>(
                                begin: 0.8,
                                end: 1,
                              ).animate(anim),
                              child: child,
                            ),
                          ),
                          child: soldOut
                              ? const _SoldOutBadge(key: ValueKey('soldout'))
                              : inCart
                              ? _QtyStepper(
                                  key: const ValueKey('stepper'),
                                  quantity: quantity,
                                  onIncrease: onIncrease ?? onAdd,
                                  onDecrease: onDecrease,
                                )
                              : _AddButton(
                                  key: const ValueKey('add'),
                                  onTap: onAdd,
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
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    // 48×48 tap area around a 38px visual circle.
    return PressableScale(
      pressedScale: 0.85,
      haptic: true,
      onTap: onTap,
      child: const SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.accent,
              shape: BoxShape.circle,
            ),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Icon(Icons.add_rounded, size: 22, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrease;
  final VoidCallback? onDecrease;

  const _QtyStepper({
    super.key,
    required this.quantity,
    required this.onIncrease,
    this.onDecrease,
  });

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap) => PressableScale(
      pressedScale: 0.85,
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
      child: SizedBox(
        width: 36,
        height: 40,
        child: Icon(icon, size: 18, color: AppColors.accent),
      ),
    );

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, onDecrease),
          SafeSwitcher(
            duration: Motion.fast,
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Text(
              '$quantity',
              key: ValueKey(quantity),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
          btn(Icons.add_rounded, onIncrease),
        ],
      ),
    );
  }
}

/// Shown instead of the "+" button while the item is sold out for today.
class _SoldOutBadge extends StatelessWidget {
  const _SoldOutBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        context.l10n.soldOutToday,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

/// Blurred, dimmed photo with a small "unavailable" mark on top.
class _UnavailableImage extends StatelessWidget {
  final String image;
  final double size;
  const _UnavailableImage({required this.image, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
            child: AppImage(image, width: size, height: size),
          ),
          ColoredBox(color: AppColors.background.withValues(alpha: 0.45)),
          const Center(
            child: Icon(
              Icons.schedule_rounded,
              size: 22,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}
