import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

import '../../common/widgets/animations.dart';
import '../../common/widgets/app_image.dart';
import '../models/category.dart';

/// Horizontal category chips.
/// - selection animates (border, background tint, icon/label colour, scale)
/// - the selected chip is scrolled into view automatically.
class CategoryIconStrip extends StatefulWidget {
  final List<Category> categories;
  final String? selectedId;
  final Map<String, String>? iconAssetByCategoryId; // id -> asset path
  final ValueChanged<String> onSelected;
  final Map<String, String>? subtitleByCategoryId; // id -> subtitle text
  final Map<String, IconData>? iconByCategoryId; // id -> icon (no picture)

  const CategoryIconStrip({
    super.key,
    required this.categories,
    required this.selectedId,
    required this.onSelected,
    this.iconAssetByCategoryId,
    this.subtitleByCategoryId,
    this.iconByCategoryId,
  });

  /// Height of the strip (also used by the menu's loading skeleton).
  static const height = 118.0;

  @override
  State<CategoryIconStrip> createState() => _CategoryIconStripState();
}

class _CategoryIconStripState extends State<CategoryIconStrip> {
  static const _chipWidth = 86.0;
  static const _pad = 5.0;
  // The photo fills the chip's width: small box, big picture.
  static const _imageW = _chipWidth - 2 * _pad;
  static const _imageH = 54.0;
  static const _gap = 12.0;
  static const _sidePadding = 16.0;

  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToSelected(false),
    );
  }

  @override
  void didUpdateWidget(CategoryIconStrip old) {
    super.didUpdateWidget(old);
    if (old.selectedId != widget.selectedId) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToSelected(true),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Centers the selected chip. Only the horizontal list moves
  /// (Scrollable.ensureVisible would also scroll the whole menu vertically).
  void _scrollToSelected(bool animate) {
    if (!mounted || !_controller.hasClients) return;
    final index = widget.categories.indexWhere(
      (c) => c.id == widget.selectedId,
    );
    if (index < 0) return;

    final pos = _controller.position;
    final chipStart = _sidePadding + index * (_chipWidth + _gap);
    final target = (chipStart - (pos.viewportDimension - _chipWidth) / 2).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );

    if (animate) {
      _controller.animateTo(target, duration: Motion.slow, curve: Motion.curve);
    } else {
      _controller.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: CategoryIconStrip.height,
      child: ListView.separated(
        controller: _controller,
        padding: const EdgeInsets.symmetric(
          horizontal: _sidePadding,
          vertical: 4,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: widget.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: _gap),
        itemBuilder: (_, i) {
          final c = widget.categories[i];
          return _CategoryChip(
            title: c.title,
            subtitle: widget.subtitleByCategoryId?[c.id],
            iconPath: widget.iconAssetByCategoryId?[c.id],
            icon: widget.iconByCategoryId?[c.id],
            selected: c.id == widget.selectedId,
            onTap: () {
              if (c.id != widget.selectedId) HapticFeedback.selectionClick();
              widget.onSelected(c.id);
            },
          );
        },
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? iconPath;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.title,
    required this.subtitle,
    required this.iconPath,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);

    return PressableScale(
      onTap: onTap,
      pressedScale: 0.92,
      child: AnimatedScale(
        scale: selected ? 1.0 : 0.95,
        duration: Motion.normal,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: Motion.normal,
          curve: Motion.curve,
          width: _CategoryIconStripState._chipWidth,
          padding: const EdgeInsets.all(_CategoryIconStripState._pad),
          decoration: BoxDecoration(
            color: selected
                ? Color.alphaBlend(
                    AppColors.accent.withValues(alpha: 0.12),
                    AppColors.surface,
                  )
                : AppColors.surface,
            borderRadius: radius,
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (iconPath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  // Asset or uploaded photo (URL) — AppImage handles both.
                  child: AppImage(
                    iconPath!,
                    width: _CategoryIconStripState._imageW,
                    height: _CategoryIconStripState._imageH,
                  ),
                )
              else
                TweenAnimationBuilder<Color?>(
                  tween: ColorTween(
                    end: selected ? AppColors.accent : AppColors.textMuted,
                  ),
                  duration: Motion.normal,
                  // Same box as a photo, so all chips line up.
                  builder: (_, color, __) => SizedBox(
                    width: _CategoryIconStripState._imageW,
                    height: _CategoryIconStripState._imageH,
                    child: Icon(
                      icon ?? Icons.category_outlined,
                      size: 34,
                      color: color,
                    ),
                  ),
                ),
              const SizedBox(height: 5),
              AnimatedDefaultTextStyle(
                duration: Motion.normal,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
