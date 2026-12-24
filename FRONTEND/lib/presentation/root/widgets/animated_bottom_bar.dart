import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../common/widgets/animations.dart';
import 'package:flutter_foodapp/presentation/common/widgets/safe_switcher.dart';

class AnimatedNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badge;

  const AnimatedNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badge = 0,
  });
}

/// Bottom navigation:
/// - dark bar with rounded top corners and a soft shadow above it,
/// - every tab shows its icon and name (easier to read than icons alone),
/// - a gold pill and a short glowing line slide to the selected tab,
/// - outlined → filled icon swap with a small pop,
/// - a badge that bumps every time the count changes,
/// - light haptic feedback on tap.
class AnimatedBottomBar extends StatelessWidget {
  final int currentIndex;
  final List<AnimatedNavItem> items;
  final ValueChanged<int> onTap;

  const AnimatedBottomBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  static const _height = 62.0;
  static const _slide = Duration(milliseconds: 420);
  static const _slideCurve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.accent.withValues(alpha: 0.18)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10,
          6,
          10,
          bottomInset > 0 ? bottomInset * 0.7 : 8,
        ),
        child: SizedBox(
          height: _height,
          child: LayoutBuilder(
            builder: (context, c) {
              final tabW = c.maxWidth / items.length;
              final pillW = (tabW - 12).clamp(40.0, 76.0);
              final start = tabW * currentIndex;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Short glowing line on the top edge.
                  AnimatedPositionedDirectional(
                    duration: _slide,
                    curve: _slideCurve,
                    top: -6,
                    start: start + (tabW - 28) / 2,
                    width: 28,
                    height: 3,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(3),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.6),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Soft pill behind the selected icon.
                  AnimatedPositionedDirectional(
                    duration: _slide,
                    curve: _slideCurve,
                    top: 6,
                    start: start + (tabW - pillW) / 2,
                    width: pillW,
                    height: 30,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        Expanded(
                          child: _NavButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () {
                              if (i != currentIndex) {
                                HapticFeedback.selectionClick();
                              }
                              onTap(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final AnimatedNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.9,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 9),
            _BadgedIcon(
              icon: selected ? item.activeIcon : item.icon,
              selected: selected,
              badge: item.badge,
            ),
            const SizedBox(height: 9),
            // Shrinks rather than cuts a long name (small phones, big text).
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: Motion.normal,
                    style: (DefaultTextStyle.of(context).style).copyWith(
                      color: selected ? AppColors.accent : AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      letterSpacing: 0.2,
                    ),
                    child: Text(item.label, maxLines: 1),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgedIcon extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final int badge;

  const _BadgedIcon({
    required this.icon,
    required this.selected,
    required this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedScale(
          scale: selected ? 1.08 : 1,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          child: SafeSwitcher(
            duration: Motion.normal,
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: Tween<double>(begin: 0.7, end: 1).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Icon(
              icon,
              key: ValueKey(icon),
              size: 24,
              color: selected ? AppColors.accent : AppColors.textMuted,
            ),
          ),
        ),
        PositionedDirectional(
          end: -8,
          top: -6,
          child: AnimatedScale(
            scale: badge > 0 ? 1 : 0,
            duration: Motion.normal,
            curve: Curves.easeOutBack,
            child: BumpOnChange(
              value: badge,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.card, width: 1.5),
                ),
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Like IndexedStack (keeps every tab's state and scroll position) but
/// cross-fades + slightly slides between tabs instead of jumping.
class FadeIndexedStack extends StatelessWidget {
  final int index;
  final List<Widget> children;

  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            child: ExcludeSemantics(
              excluding: i != index,
              // The fade itself must keep ticking, so TickerMode only wraps
              // the page (pauses its own animations while hidden).
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: Motion.normal,
                curve: Curves.easeOut,
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.015),
                  duration: Motion.normal,
                  curve: Motion.curve,
                  child: TickerMode(enabled: i == index, child: children[i]),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
