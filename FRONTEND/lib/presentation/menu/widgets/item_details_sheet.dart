import 'favorite_button.dart';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/utils/money.dart';

import '../../common/widgets/animations.dart';
import '../../common/widgets/app_image.dart';
import '../models/menu_item.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

/// Full view of one menu item: big photo, full description, quantity and
/// "Add to cart · total". Returns the chosen quantity (null = closed).
///
/// [heroTag]: the menu photo with this tag grows into the big photo (and
/// shrinks back on close).
Future<int?> showItemDetails(
  BuildContext context, {
  required MenuItemModel item,
  int inCart = 0,
  String? heroTag,
}) {
  HapticFeedback.selectionClick();
  return Navigator.of(context).push<int>(
    _ItemSheetRoute(
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      builder: (_) =>
          _ItemDetails(item: item, inCart: inCart, heroTag: heroTag),
    ),
  );
}

/// Hero tag of a menu item's photo.
String itemHeroTag(MenuItemModel item) => 'menu-photo-${item.id}';

/// Bottom sheet as a page route: looks and behaves like the modal sheet
/// (slides up, dim backdrop, tap outside or drag the photo down to close),
/// but as a PageRoute it lets the photo fly in with a Hero animation.
class _ItemSheetRoute extends PageRoute<int> {
  final WidgetBuilder builder;

  _ItemSheetRoute({required this.builder, required this.barrierLabel});

  @override
  final String? barrierLabel;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => true;

  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    return Align(
      alignment: Alignment.bottomCenter,
      child: _DraggableSheet(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: size.height - top,
            maxWidth: 640,
          ),
          child: Material(
            color: AppColors.background,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: builder(context),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            ),
          ),
      child: child,
    );
  }
}

/// Lets the photo area drag the whole sheet down; far/fast enough closes it.
class _DraggableSheet extends StatefulWidget {
  final Widget child;
  const _DraggableSheet({required this.child});

  @override
  State<_DraggableSheet> createState() => _DraggableSheetState();
}

class _DraggableSheetState extends State<_DraggableSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _back;
  double _dy = 0;
  double _from = 0;

  @override
  void initState() {
    super.initState();
    // Created up front: a controller first touched in dispose() would look
    // up the (already removed) tree and throw.
    _back = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() => setState(() => _dy = _from * (1 - _back.value)));
  }

  void _update(DragUpdateDetails d) {
    _back.stop();
    setState(() => _dy = (_dy + d.delta.dy).clamp(0.0, double.infinity));
  }

  void _end(DragEndDetails d) {
    if (_dy > 120 || d.velocity.pixelsPerSecond.dy > 700) {
      Navigator.of(context).pop();
      return;
    }
    _from = _dy;
    _back.forward(from: 0);
  }

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _SheetDrag(
      onUpdate: _update,
      onEnd: _end,
      child: Transform.translate(offset: Offset(0, _dy), child: widget.child),
    );
  }
}

class _SheetDrag extends InheritedWidget {
  final GestureDragUpdateCallback onUpdate;
  final GestureDragEndCallback onEnd;

  const _SheetDrag({
    required this.onUpdate,
    required this.onEnd,
    required super.child,
  });

  static _SheetDrag? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SheetDrag>();

  @override
  bool updateShouldNotify(_SheetDrag old) => false;
}

class _ItemDetails extends StatefulWidget {
  final MenuItemModel item;
  final int inCart;
  final String? heroTag;
  const _ItemDetails({required this.item, required this.inCart, this.heroTag});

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
    // No photo → a shorter header with the logo, not a big empty box.
    final hasPhoto = item.image.trim().isNotEmpty;
    final imageHeight = hasPhoto
        ? (size.width * 0.8).clamp(220.0, 380.0)
        : (size.width * 0.55).clamp(190.0, 240.0);
    final description = item.description?.trim() ?? '';

    final drag = _SheetDrag.of(context);
    final photo = SizedBox(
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
                brandPlaceholder: true,
              ),
            )
          : AppImage(item.image, height: imageHeight, brandPlaceholder: true),
    );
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
                  GestureDetector(
                    // Dragging the photo down closes the sheet.
                    onVerticalDragUpdate: drag?.onUpdate,
                    onVerticalDragEnd: drag?.onEnd,
                    child: Stack(
                      children: [
                        widget.heroTag == null
                            ? photo
                            : Hero(tag: widget.heroTag!, child: photo),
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
                            child: SafeSwitcher(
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
            child: SafeSwitcher(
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
