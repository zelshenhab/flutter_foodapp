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
        cacheWidth: _decodeWidth(context),
        frameBuilder: _reveal,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }

    return Image.asset(
      s,
      width: width,
      height: height,
      fit: fit,
      // Bundled photos are up to 1280 px wide: decoding them at full size
      // for a 100 px thumbnail is what makes scrolling stutter on Android.
      cacheWidth: _decodeWidth(context),
      // Bundled photos decode in a few ms: a still tile, no shimmer.
      frameBuilder: (c, child, frame, sync) =>
          _reveal(c, child, frame, sync, shimmer: false),
      errorBuilder: (_, __, ___) => _placeholder(),
    );
  }

  /// Width to decode the photo at, so it is sharp but no bigger than needed.
  /// Only the width can be given (the height follows the photo's shape), so
  /// for "cover" boxes it is made wide enough that photos up to 1.8 : 1
  /// still fill the box's height without being blown up. Null (full size)
  /// when the box width isn't known.
  int? _decodeWidth(BuildContext context) {
    final w = width;
    if (w == null || !w.isFinite) return null;
    final h = (height != null && height!.isFinite) ? height! : 0.0;
    final side = fit == BoxFit.cover ? (h * 1.8 > w ? h * 1.8 : w) : w;
    return (side * MediaQuery.devicePixelRatioOf(context)).round();
  }

  /// Until the first frame is decoded the shimmering placeholder shows; then
  /// the photo fades in with a slight zoom-out instead of popping in.
  /// Images already in memory ([wasSync]) show straight away.
  Widget _reveal(
    BuildContext context,
    Widget child,
    int? frame,
    bool wasSync, {
    bool shimmer = true,
  }) {
    if (wasSync) return child;
    final ready = frame != null;
    // Clip so the zoom never spills outside the image's box.
    return ClipRect(
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(child: _placeholder(loading: true, shimmer: shimmer)),
          AnimatedOpacity(
            opacity: ready ? 1 : 0,
            duration: Motion.normal,
            curve: Curves.easeOut,
            child: AnimatedScale(
              scale: ready ? 1 : 1.04,
              duration: Motion.slow,
              curve: Motion.curve,
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  /// Soft brand-tinted tile with a pastry icon, sized to the space it fills.
  Widget _placeholder({bool loading = false, bool shimmer = true}) {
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
    return loading && shimmer ? AppShimmer(child: box) : box;
  }
}
