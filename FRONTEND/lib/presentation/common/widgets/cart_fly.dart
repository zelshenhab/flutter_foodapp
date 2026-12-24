import 'package:material_ui/material_ui.dart';
import 'package:flutter_foodapp/core/theme/app_colors.dart';

import 'animations.dart';
import 'app_image.dart';

/// "Add to cart" animation: a copy of the item photo flies from where it was
/// tapped to the cart tab in the bottom bar (whose badge then bumps).
class CartFly {
  CartFly._();

  /// Mounted anchors by id. No GlobalKeys here: the same id can be on
  /// screen twice (e.g. the old and the new home during the switch after
  /// signing in), which a GlobalKey turns into a crash.
  static final Map<String, List<State>> _anchors = {};

  /// Id of the bottom bar anchor; the cart is its middle tab.
  static const barId = '__cart_bar__';

  static void _add(String id, State s) => (_anchors[id] ??= []).add(s);

  static void _remove(String id, State s) {
    final list = _anchors[id];
    if (list == null) return;
    list.remove(s);
    if (list.isEmpty) _anchors.remove(id);
  }

  static void fly(BuildContext context, String id, String image) {
    final from = _rectOf(id);
    final bar = _rectOf(barId);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (from == null || bar == null || overlay == null) return;
    if (MediaQuery.disableAnimationsOf(context)) return;

    final to = Offset(bar.center.dx, bar.top + 26);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _Flyer(
        from: from,
        to: to,
        image: image,
        onDone: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }

  /// Where the newest still-visible anchor with [id] is on screen.
  static Rect? _rectOf(String id) {
    for (final st in (_anchors[id] ?? const <State>[]).reversed) {
      if (!st.mounted) continue;
      final box = st.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      return box.localToGlobal(Offset.zero) & box.size;
    }
    return null;
  }
}

/// Marks [child] as a start point (an item photo) or, with
/// [CartFly.barId], the end point of the "fly to cart" animation.
class CartFlyAnchor extends StatefulWidget {
  final String id;
  final Widget child;

  const CartFlyAnchor({super.key, required this.id, required this.child});

  @override
  State<CartFlyAnchor> createState() => _CartFlyAnchorState();
}

class _CartFlyAnchorState extends State<CartFlyAnchor> {
  @override
  void initState() {
    super.initState();
    CartFly._add(widget.id, this);
  }

  @override
  void didUpdateWidget(CartFlyAnchor old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      CartFly._remove(old.id, this);
      CartFly._add(widget.id, this);
    }
  }

  @override
  void dispose() {
    CartFly._remove(widget.id, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Flyer extends StatefulWidget {
  final Rect from;
  final Offset to;
  final String image;
  final VoidCallback onDone;

  const _Flyer({
    required this.from,
    required this.to,
    required this.image,
    required this.onDone,
  });

  @override
  State<_Flyer> createState() => _FlyerState();
}

class _FlyerState extends State<_Flyer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.from.center;
    final end = widget.to;
    // Arc: the control point sits above the start, so the photo "jumps" first.
    final control = Offset((start.dx + end.dx) / 2, start.dy - 120);
    final startSize = widget.from.shortestSide;
    const endSize = 20.0;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = Motion.curve.transform(_c.value);
          final u = 1 - t;
          final p = start * (u * u) + control * (2 * u * t) + end * (t * t);
          final size = startSize + (endSize - startSize) * t;
          final opacity = _c.value < 0.8 ? 1.0 : (1 - _c.value) / 0.2;

          // Draw at the start size and scale, so a network photo isn't
          // re-decoded at a new size every frame.
          final radius = startSize / 2 * t + 10 * u;
          return Stack(
            children: [
              Positioned(
                left: p.dx - startSize / 2,
                top: p.dy - startSize / 2,
                width: startSize,
                height: startSize,
                child: Transform.scale(
                  scale: size / startSize,
                  child: Opacity(
                    opacity: opacity.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(color: AppColors.accent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.35),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(radius),
                        child: AppImage(
                          widget.image,
                          width: startSize,
                          height: startSize,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
