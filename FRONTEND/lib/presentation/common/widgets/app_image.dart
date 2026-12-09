import 'package:flutter/material.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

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
      src != null && (src!.startsWith('http://') || src!.startsWith('https://'));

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
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _placeholder(loading: true),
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

  Widget _placeholder({bool loading = false}) {
    return Container(
      width: width,
      height: height,
      color: AppColors.surface,
      alignment: Alignment.center,
      child: loading
          ? const SizedBox.shrink()
          : Icon(
              Icons.bakery_dining_outlined,
              color: AppColors.border,
              size: (width ?? 48) * 0.45,
            ),
    );
  }
}
