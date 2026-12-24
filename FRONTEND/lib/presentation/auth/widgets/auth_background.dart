import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

/// Dark page with a soft gold light from the top (behind the logo) and a
/// fainter one in the bottom corner. Static, so it costs nothing to draw.
class AuthBackground extends StatelessWidget {
  final Widget child;
  const AuthBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -1.15),
          radius: 1.25,
          colors: [
            AppColors.accent.withValues(alpha: 0.18),
            AppColors.accent.withValues(alpha: 0.05),
            AppColors.accent.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: AlignmentDirectional.bottomEnd.resolve(
              Directionality.of(context),
            ),
            radius: 0.9,
            colors: [
              AppColors.accent.withValues(alpha: 0.08),
              AppColors.accent.withValues(alpha: 0),
            ],
          ),
        ),
        child: child,
      ),
    );
  }
}
