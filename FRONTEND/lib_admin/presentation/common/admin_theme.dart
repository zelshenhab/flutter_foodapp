import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';
import 'package:flutter_foodapp/core/theme/app_theme.dart';

/// Admin theme = the mobile app theme (same palette & components) plus a few
/// desktop-specific pieces (navigation rail, tables).
ThemeData buildAdminTheme() {
  final base = buildAppTheme();

  return base.copyWith(
    // Desktop/web: no iOS-style page slides.
    pageTransitionsTheme: const PageTransitionsTheme(),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.accent.withValues(alpha: 0.18),
      selectedIconTheme: const IconThemeData(color: AppColors.accent),
      unselectedIconTheme: const IconThemeData(color: AppColors.textMuted),
      selectedLabelTextStyle: const TextStyle(
        color: AppColors.accent,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      unselectedLabelTextStyle: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 12,
      ),
    ),
    dataTableTheme: const DataTableThemeData(
      headingTextStyle: TextStyle(
        fontWeight: FontWeight.w800,
        color: AppColors.text,
      ),
      dividerThickness: 1,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      textStyle: const TextStyle(color: AppColors.text, fontSize: 12),
    ),
  );
}
