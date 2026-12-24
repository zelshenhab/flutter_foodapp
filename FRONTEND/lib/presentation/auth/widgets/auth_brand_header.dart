import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/l10n/app_localizations.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

/// Gold logo, brand name and a short tagline (same logo as the app icon and
/// launch screen), shared by the sign-in screens.
class AuthBrandHeader extends StatelessWidget {
  /// Logo size; the code screen uses a smaller one.
  final double logoSize;
  final bool showTagline;

  const AuthBrandHeader({
    super.key,
    this.logoSize = 150,
    this.showTagline = true,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Soft gold glow behind the logo.
        // (The logo file has empty space around the mark, so the glow box
        // is the logo's own size.)
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                AppColors.accent.withValues(alpha: 0.16),
                AppColors.accent.withValues(alpha: 0),
              ],
            ),
          ),
          alignment: Alignment.center,
          child: Image.asset(
            'assets/images/logo_gold.png',
            width: logoSize,
            height: logoSize,
            semanticLabel: l10n.appName,
          ),
        ),
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [AppColors.accent, Color.fromARGB(255, 198, 167, 66)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ).createShader(bounds),
          child: Text(
            l10n.appName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
              color: Colors.white,
            ),
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            l10n.authTagline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}
