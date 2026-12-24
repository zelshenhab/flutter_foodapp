import 'package:material_ui/material_ui.dart';

/// The app's existing palette, collected in one place.
/// (No new colors — these are the values already used across the screens.)
class AppColors {
  AppColors._();

  /// Scaffold / page background.
  static const background = Color(0xFF121212);

  /// Bottom bar, sheets, chips.
  static const surface = Color(0xFF1E1E1E);

  /// Cards, tiles, toasts.
  static const card = Color(0xFF1A1A1A);

  /// Borders, dividers, input fills.
  static const border = Color(0xFF2A2A2A);

  /// Primary text.
  static const text = Color(0xFFEDEDED);

  /// Secondary / hint text.
  static const textMuted = Color(0xFFA7A7A7);

  /// Brand gold.
  static const accent = Color.fromARGB(255, 199, 160, 34);

  /// Error (same red as the error toast).
  static const error = Color(0xFFFF6B6B);

  /// Success (same green as the success toast).
  static const success = Color(0xFF4CAF50);
}
