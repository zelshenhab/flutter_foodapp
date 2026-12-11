import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foodapp/core/favorites_cubit.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

/// Heart toggle on a dark round backing; pops a little when switched on.
class FavoriteButton extends StatelessWidget {
  final String itemId;

  /// Diameter of the round backing.
  final double size;

  const FavoriteButton({super.key, required this.itemId, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final fav = context.select<FavoritesCubit, bool>(
      (c) => c.state.contains(itemId),
    );
    final l10n = context.l10n;
    return Semantics(
      button: true,
      toggled: fav,
      label: fav ? l10n.removeFromFavorites : l10n.addToFavorites,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          context.read<FavoritesCubit>().toggle(itemId);
        },
        // Hit area never smaller than 40 even when the circle is.
        child: SizedBox(
          width: size < 40 ? 40 : size,
          height: size < 40 ? 40 : size,
          child: Center(
            child: Container(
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
                  fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: size * 0.55,
                  color: fav ? AppColors.accent : AppColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
