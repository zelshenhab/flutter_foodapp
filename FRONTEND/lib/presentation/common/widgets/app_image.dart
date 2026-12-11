import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

import 'animations.dart';

/// Menu photo that works with both kinds of image the dashboard can set:
/// a bundled asset ("assets/images/…") or an uploaded photo (https URL).
/// Anything missing/broken shows a neutral placeholder instead of an error.
class AppImage extends StatelessWidget {
  final String? src;
  final double? width;
  final double? height;
  final BoxFit fit;

  const AppImage(
    this.src, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  bool get _isNetwork =>
      src != null &&
      (src!.startsWith('http://') || src!.startsWith('https://'));

  @override
  Widget build(BuildContext context) {
    final s = src?.trim() ?? '';
    if (s.isEmpty) return _placeholder();

    if (_isNetwork) {
      return Image.network(
        s,
        width: width,
        height: height,
        fit: fit,
        // Decode at display size — uploaded photos can be large.
        cacheWidth: width == null
            ? null
            : (width! * MediaQuery.devicePixelRatioOf(context)).round(),
        // Fade the photo in over the placeholder instead of popping in.
        frameBuilder: (context, child, frame, wasSync) {
          if (wasSync) return child;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(child: _placeholder(loading: true)),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: child,
              ),
            ],
          );
        },
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return Image.asset(
      s,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  /// Soft brand-tinted tile with a pastry icon, sized to the space it fills.
  Widget _placeholder({bool loading = false}) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accent.withValues(alpha: 0.10), AppColors.surface],
        ),
      ),
      alignment: Alignment.center,
      child: LayoutBuilder(
        builder: (_, c) {
          final side = [
            if (c.maxWidth.isFinite) c.maxWidth,
            if (c.maxHeight.isFinite) c.maxHeight,
          ].fold<double>(96, (a, b) => a < b ? a : b);
          return Icon(
            Icons.bakery_dining_rounded,
            color: AppColors.accent.withValues(alpha: loading ? 0.18 : 0.45),
            size: (side * 0.4).clamp(16, 64).toDouble(),
          );
        },
      ),
    );
    return loading ? AppShimmer(child: box) : box;
  }
}
