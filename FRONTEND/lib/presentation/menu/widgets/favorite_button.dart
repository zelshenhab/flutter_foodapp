import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

/// Heart toggle on a dark round backing. Switching it on pops the heart and
/// throws a small ring of gold dots outward.
class FavoriteButton extends StatefulWidget {
  final String itemId;

  /// Diameter of the round backing.
  final double size;

  const FavoriteButton({super.key, required this.itemId, this.size = 40});

  @override
  State<FavoriteButton> createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst;

  @override
  void initState() {
    super.initState();
    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  void _toggle(bool wasFav) {
    HapticFeedback.lightImpact();
    if (!wasFav) _burst.forward(from: 0);
    context.read<FavoritesCubit>().toggle(widget.itemId);
  }

  @override
  Widget build(BuildContext context) {
    final fav = context.select<FavoritesCubit, bool>(
      (c) => c.state.contains(widget.itemId),
    );
    final l10n = context.l10n;
    final size = widget.size;
    final hit = size < 40 ? 40.0 : size;

    return Semantics(
      button: true,
      toggled: fav,
      label: fav ? l10n.removeFromFavorites : l10n.addToFavorites,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _toggle(fav),
        // Hit area never smaller than 40 even when the circle is.
        child: SizedBox(
          width: hit,
          height: hit,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.background.withValues(alpha: 0.6),
                ),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(fav),
                  tween: Tween(begin: fav ? 0.6 : 1, end: 1),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: Icon(
                    fav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: size * 0.55,
                    color: fav ? AppColors.accent : AppColors.text,
                  ),
                ),
              ),
              // The burst draws outside the button without taking space.
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (_, __) => _burst.isAnimating
                      ? OverflowBox(
                          maxWidth: size * 2.2,
                          maxHeight: size * 2.2,
                          child: CustomPaint(
                            size: Size.square(size * 2.2),
                            painter: _BurstPainter(_burst.value, size),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double t;
  final double button;
  _BurstPainter(this.t, this.button);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ease = Curves.easeOutCubic.transform(t);
    final fade = (1 - t).clamp(0.0, 1.0);
    const count = 8;
    final start = button * 0.35;
    final end = button * 0.95;
    for (var i = 0; i < count; i++) {
      final a = (i / count) * 2 * math.pi - math.pi / 2;
      final r = start + (end - start) * ease;
      final dot = (button * 0.09) * (1 - ease * 0.6);
      final p = Paint()
        ..color = AppColors.accent.withValues(alpha: fade)
        ..isAntiAlias = true;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, dot, p);
    }
    // Soft ring that widens and fades.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * fade
      ..color = AppColors.accent.withValues(alpha: 0.6 * fade);
    canvas.drawCircle(c, start + (end - start) * 0.8 * ease, ring);
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
