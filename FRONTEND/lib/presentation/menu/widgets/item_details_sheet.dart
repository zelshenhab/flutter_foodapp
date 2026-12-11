import 'favorite_button.dart';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

import '../../common/widgets/animations.dart';
import '../../common/widgets/app_image.dart';
import '../models/menu_item.dart';

/// Full view of one menu item: big photo, full description, quantity and
/// "Add to cart · total". Returns the chosen quantity (null = closed).
Future<int?> showItemDetails(
  BuildContext context, {
  required MenuItemModel item,
  int inCart = 0,
}) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    // Our own handle sits on the photo; the theme's would add a strip above it.
    showDragHandle: false,
    useSafeArea: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => _ItemDetails(item: item, inCart: inCart),
  );
}

class _ItemDetails extends StatefulWidget {
  final MenuItemModel item;
  final int inCart;
  const _ItemDetails({required this.item, required this.inCart});

  @override
  State<_ItemDetails> createState() => _ItemDetailsState();
}

class _ItemDetailsState extends State<_ItemDetails> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final item = widget.item;
    final size = MediaQuery.sizeOf(context);
    final imageHeight = (size.width * 0.8).clamp(220.0, 380.0);
    final description = item.description?.trim() ?? '';

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: size.height * 0.92),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: imageHeight,
                        child: item.soldOut
                            ? ImageFiltered(
                                // decal: the blur stays inside the photo
                                // instead of glowing past its edges.
                                imageFilter: ImageFilter.blur(
                                  sigmaX: 6,
                                  sigmaY: 6,
                                  tileMode: TileMode.decal,
                                ),
                                child: AppImage(
                                  item.image,
                                  height: imageHeight,
                                ),
                              )
                            : AppImage(item.image, height: imageHeight),
                      ),
                      // Soft fade into the sheet so the text below reads well.
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              stops: const [0.55, 1],
                              colors: [
                                Colors.transparent,
                                AppColors.background.withValues(alpha: 0.95),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Grab handle.
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 12,
                        start: 12,
                        child: FavoriteButton(itemId: item.id, size: 48),
                      ),
                      PositionedDirectional(
                        top: 12,
                        end: 12,
                        child: Material(
                          color: AppColors.background.withValues(alpha: 0.6),
                          shape: const CircleBorder(),
                          child: IconButton(
                            icon: const Icon(Icons.close_rounded),
                            color: AppColors.text,
                            onPressed: () => Navigator.pop(context),
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: FadeSlideIn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            money(item.price),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: item.soldOut
                                  ? AppColors.textMuted
                                  : AppColors.accent,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              description,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                          ],
                          if (widget.inCart > 0 && !item.soldOut) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Icon(
                                  Icons.shopping_bag_outlined,
                                  size: 18,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l10n.inCartCount(widget.inCart),
                                  style: const TextStyle(
                                    color: AppColors.accent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bottom bar: quantity + add, always visible.
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: item.soldOut
                ? Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.unavailableLong,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      _Stepper(
                        qty: _qty,
                        onChanged: (v) => setState(() => _qty = v),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              Navigator.pop(context, _qty);
                            },
                            child: AnimatedSwitcher(
                              duration: Motion.fast,
                              child: Text(
                                l10n.addToCartFor(money(item.price * _qty)),
                                key: ValueKey(_qty),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int qty;
  final ValueChanged<int> onChanged;
  const _Stepper({required this.qty, required this.onChanged});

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
        width: 44,
        height: 52,
        child: Icon(
          icon,
          color: onTap == null ? AppColors.textMuted : AppColors.accent,
        ),
      ),
    );

    return Container(
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        color: AppColors.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, qty > 1 ? () => onChanged(qty - 1) : null),
          SizedBox(
            width: 28,
            child: AnimatedSwitcher(
              duration: Motion.fast,
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Text(
                '$qty',
                key: ValueKey(qty),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ),
          btn(Icons.add_rounded, qty < 99 ? () => onChanged(qty + 1) : null),
        ],
      ),
    );
  }
}
