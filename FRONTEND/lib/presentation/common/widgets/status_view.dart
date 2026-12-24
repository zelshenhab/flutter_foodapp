import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'animations.dart';
import 'gold_refresh.dart';

/// The one look for every empty / error / "sign in first" screen: a glowing
/// gold medallion (red for errors) that pops in, a bold title, a soft
/// explanation and up to two buttons.
class StatusView extends StatelessWidget {
  final IconData icon;

  /// Small round badge on the medallion's corner (e.g. a bag on a receipt).
  final IconData? badgeIcon;
  final String? title;
  final String message;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;
  final bool isError;

  /// Smaller medallion for tight places (e.g. inside the menu list).
  final bool compact;

  const StatusView({
    super.key,
    required this.icon,
    required this.message,
    this.badgeIcon,
    this.title,
    this.actionLabel,
    this.actionIcon = Icons.refresh_rounded,
    this.onAction,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
    this.isError = false,
    this.compact = false,
  });

  const StatusView.error({
    super.key,
    required this.message,
    this.title,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
  }) : icon = Icons.wifi_off_rounded,
       badgeIcon = null,
       actionIcon = Icons.refresh_rounded,
       isError = true,
       compact = false;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.error : AppColors.accent;
    final side = compact ? 84.0 : 116.0;

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 32,
          vertical: compact ? 28 : 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PopIn(
              child: _Medallion(
                icon: icon,
                badgeIcon: badgeIcon,
                color: color,
                side: side,
              ),
            ),
            SizedBox(height: compact ? 14 : 22),
            FadeSlideIn(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: compact ? 17 : 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: onAction,
                      icon: Icon(actionIcon, size: 18),
                      label: Text(actionLabel!),
                    ),
                  ],
                  if (secondaryLabel != null && onSecondary != null) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: onSecondary,
                      icon: Icon(
                        secondaryIcon ?? Icons.arrow_forward,
                        size: 18,
                      ),
                      label: Text(secondaryLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Scales from 0.8 with a little overshoot, once.
class _PopIn extends StatelessWidget {
  final Widget child;
  const _PopIn({required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (_, v, c) => Transform.scale(scale: v, child: c),
      child: child,
    );
  }
}

class _Medallion extends StatelessWidget {
  final IconData icon;
  final IconData? badgeIcon;
  final Color color;
  final double side;

  const _Medallion({
    required this.icon,
    required this.badgeIcon,
    required this.color,
    required this.side,
  });

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withValues(alpha: 0.20),
            color.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(color: color.withValues(alpha: 0.32)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.16),
            blurRadius: 32,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Icon(icon, size: side * 0.44, color: color),
    );
    if (badgeIcon == null) return circle;
    final badge = side * 0.36;
    return SizedBox(
      width: side + badge * 0.3,
      height: side + badge * 0.1,
      child: Stack(
        alignment: Alignment.center,
        children: [
          circle,
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: Container(
              width: badge,
              height: badge,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                border: Border.all(color: AppColors.background, width: 3),
              ),
              child: Icon(badgeIcon, size: badge * 0.48, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps a non-scrollable child so pull-to-refresh still works on
/// empty / error screens.
class RefreshableStatus extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const RefreshableStatus({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GoldRefresh(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        ),
      ),
    );
  }
}
