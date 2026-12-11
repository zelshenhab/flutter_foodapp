import 'package:flutter/material.dart';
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

/// Bottom navigation with:
/// - a gold pill behind the selected tab that grows in,
/// - outlined → filled icon swap with a small pop,
/// - the label sliding open only for the selected tab,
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

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(8, 8, 8, 8 + bottomInset * 0.6),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavButton(
                item: items[i],
                selected: i == currentIndex,
                onTap: () {
                  if (i != currentIndex) HapticFeedback.selectionClick();
                  onTap(i);
                },
              ),
            ),
        ],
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
    const duration = Duration(milliseconds: 320);
    const curve = Curves.easeOutBack;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: PressableScale(
        onTap: onTap,
        pressedScale: 0.9,
        child: SizedBox(
          height: 48,
          child: Center(
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 14 : 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.accent.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _BadgedIcon(
                    icon: selected ? item.activeIcon : item.icon,
                    selected: selected,
                    badge: item.badge,
                  ),
                  // Label slides open for the selected tab only; Flexible so a
                  // long label (e.g. Tatar) fades out instead of overflowing.
                  Flexible(
                    child: AnimatedSize(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: selected
                          ? Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: 8,
                              ),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0, end: 1),
                                duration: duration,
                                curve: curve,
                                builder: (_, t, child) => Opacity(
                                  opacity: t.clamp(0.0, 1.0),
                                  child: child,
                                ),
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.fade,
                                  softWrap: false,
                                  style: const TextStyle(
                                    color: AppColors.accent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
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
          scale: selected ? 1.1 : 1,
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
                  border: Border.all(color: AppColors.surface, width: 1.5),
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
