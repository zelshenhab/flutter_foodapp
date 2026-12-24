import 'favorite_button.dart';
import 'package:flutter_foodapp/presentation/common/widgets/app_image.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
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

  /// Search text to mark in the name.
  final String highlight;

  const MenuItemTile({
    super.key,
    required this.item,
    required this.onAdd,
    this.onTap,
    this.quantity = 0,
    this.onIncrease,
    this.onDecrease,
    this.heroTag,
    this.highlight = '',
  });

  Widget _withHero(Widget photo) =>
      heroTag == null ? photo : Hero(tag: heroTag!, child: photo);

  /// Photo side for the card width: large enough to sell the pastry, but
  /// leaving room for the name and buttons on narrow phones.
  static double photoSize(double width) =>
      width >= 380 ? 116 : (width >= 330 ? 104 : 88);

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);
    final inCart = quantity > 0;
    final soldOut = item.soldOut;
    final desc = item.description?.trim() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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
                  ? AppColors.accent.withValues(alpha: 0.55)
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
                    final size = photoSize(constraints.maxWidth);

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Photo(item: item, size: size, wrap: _withHero),
                        const SizedBox(width: 12),
                        Expanded(
                          // At least as tall as the photo, so the price row
                          // sits at the photo's bottom edge.
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: size),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text.rich(
                                      _highlighted(
                                        item.name,
                                        highlight,
                                        TextStyle(
                                          fontSize: 15.5,
                                          height: 1.25,
                                          fontWeight: FontWeight.w700,
                                          color: soldOut
                                              ? AppColors.textMuted
                                              : AppColors.text,
                                        ),
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (desc.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        // One line: the name gets the room.
                                        child: Text(
                                          desc,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            height: 1.3,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: Text(
                                          money(item.price),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: soldOut
                                                ? AppColors.textMuted
                                                : AppColors.accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // "+" morphs into a "− n +" stepper once
                                    // in the cart.
                                    Flexible(
                                      flex: 2,
                                      child: Align(
                                        alignment:
                                            AlignmentDirectional.centerEnd,
                                        child: SafeSwitcher(
                                          duration: Motion.normal,
                                          switchInCurve: Motion.curve,
                                          switchOutCurve: Curves.easeIn,
                                          transitionBuilder: (child, anim) =>
                                              FadeTransition(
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
                                              ? const _SoldOutBadge(
                                                  key: ValueKey('soldout'),
                                                )
                                              : inCart
                                              ? _QtyStepper(
                                                  key: const ValueKey(
                                                    'stepper',
                                                  ),
                                                  quantity: quantity,
                                                  onIncrease:
                                                      onIncrease ?? onAdd,
                                                  onDecrease: onDecrease,
                                                )
                                              : _AddButton(
                                                  key: const ValueKey('add'),
                                                  onTap: onAdd,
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

  /// [text] with every match of [query] (any case) in gold.
  static TextSpan _highlighted(String text, String query, TextStyle style) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return TextSpan(text: text, style: style);
    final lower = text.toLowerCase();
    // Lower-casing can change the length (rare letters): then don't mark.
    if (lower.length != text.length) return TextSpan(text: text, style: style);
    final spans = <TextSpan>[];
    var from = 0;
    while (true) {
      final i = lower.indexOf(q, from);
      if (i < 0) break;
      if (i > from) spans.add(TextSpan(text: text.substring(from, i)));
      spans.add(
        TextSpan(
          text: text.substring(i, i + q.length),
          style: TextStyle(
            color: AppColors.accent,
            backgroundColor: AppColors.accent.withValues(alpha: 0.14),
          ),
        ),
      );
      from = i + q.length;
    }
    if (from < text.length) spans.add(TextSpan(text: text.substring(from)));
    return TextSpan(style: style, children: spans);
  }
}

/// Item photo with the heart in the corner and, for starred items, a
/// "Bestseller" ribbon along the bottom.
class _Photo extends StatelessWidget {
  final MenuItemModel item;
  final double size;
  final Widget Function(Widget) wrap;

  const _Photo({required this.item, required this.size, required this.wrap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CartFlyAnchor(
            // Start point of the "fly to cart" animation.
            id: 'menu-${item.id}',
            child: wrap(
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: item.soldOut
                    ? _UnavailableImage(image: item.image, size: size)
                    : AppImage(item.image, width: size, height: size),
              ),
            ),
          ),
          if (item.popular && !item.soldOut)
            PositionedDirectional(
              start: 6,
              end: 6,
              bottom: 6,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _BestsellerBadge(label: context.l10n.bestseller),
                ),
              ),
            ),
          PositionedDirectional(
            top: -8,
            start: -8,
            child: FavoriteButton(itemId: item.id, size: 24),
          ),
        ],
      ),
    );
  }
}

class _BestsellerBadge extends StatelessWidget {
  final String label;
  const _BestsellerBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(5, 3, 7, 3),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 6),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            size: 12,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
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
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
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
