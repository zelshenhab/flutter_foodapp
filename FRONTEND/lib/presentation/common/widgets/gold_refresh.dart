import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Pull-to-refresh with the gold logo instead of the stock spinner: the logo
/// turns as you pull, keeps spinning while [onRefresh] runs, then shrinks
/// away. Works with both bouncing (iOS) and clamping (Android) scrolling.
/// Drop-in for [RefreshIndicator] (the child must be always scrollable).
class GoldRefresh extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const GoldRefresh({super.key, required this.onRefresh, required this.child});

  @override
  State<GoldRefresh> createState() => _GoldRefreshState();
}

class _GoldRefreshState extends State<GoldRefresh>
    with TickerProviderStateMixin {
  static const _trigger = 80.0; // pull this far to refresh
  static const _max = 130.0;
  static const _rest = 64.0; // where the logo waits while refreshing
  static const _size = 42.0;

  late final AnimationController _pos;
  late final AnimationController _spin;
  bool _armed = false;
  bool _refreshing = false;
  bool _buzzed = false;

  @override
  void initState() {
    super.initState();
    _pos = AnimationController.unbounded(vsync: this, value: 0);
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void dispose() {
    _pos.dispose();
    _spin.dispose();
    super.dispose();
  }

  void _setPull(double v) {
    final next = v.clamp(0.0, _max);
    _pos.value = next;
    if (next >= _trigger && !_buzzed) {
      _buzzed = true;
      HapticFeedback.selectionClick();
    } else if (next < _trigger) {
      _buzzed = false;
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical || _refreshing) {
      return false;
    }
    final m = n.metrics;
    final atTop = m.pixels <= m.minScrollExtent + 0.5;

    if (n is ScrollStartNotification) {
      if (n.dragDetails != null && atTop) {
        _armed = true;
        _setPull(0);
      }
    } else if (n is OverscrollNotification) {
      if (_armed && n.dragDetails != null && n.overscroll < 0) {
        // Clamping physics: nothing moves, so add some resistance ourselves.
        _setPull(_pos.value - n.overscroll * 0.55);
      }
    } else if (n is ScrollUpdateNotification) {
      if (!_armed) return false;
      if (n.dragDetails == null) {
        _release(); // finger lifted, the list is now settling
      } else if (m.pixels < m.minScrollExtent) {
        _setPull(m.minScrollExtent - m.pixels); // bouncing physics
      } else if (_pos.value > 0 && (n.scrollDelta ?? 0) > 0) {
        _setPull(_pos.value - n.scrollDelta!);
      } else if (!atTop && _pos.value == 0) {
        _armed = false; // just a normal scroll down the list
      }
    } else if (n is ScrollEndNotification) {
      if (_armed) _release();
    }
    return false;
  }

  Future<void> _release() async {
    _armed = false;
    if (_pos.value < _trigger) {
      await _pos.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
      return;
    }
    setState(() => _refreshing = true);
    _spin.repeat();
    _pos.animateTo(
      _rest,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    try {
      await widget.onRefresh();
    } catch (_) {
      // The page shows its own error; the indicator just goes away.
    }
    if (!mounted) return;
    await _pos.animateTo(
      0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeIn,
    );
    if (!mounted) return;
    _spin.stop();
    _spin.value = 0;
    setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: Listenable.merge([_pos, _spin]),
                builder: (_, __) {
                  final pull = _pos.value;
                  if (pull <= 0.5) return const SizedBox.shrink();
                  final progress = (pull / _trigger).clamp(0.0, 1.0);
                  final turns = _refreshing
                      ? _spin.value
                      : pull / _trigger * 0.75; // turns as you pull
                  final scale = _refreshing
                      ? (pull / _rest).clamp(0.0, 1.0)
                      : 0.5 + 0.5 * progress;
                  return Transform.translate(
                    offset: Offset(0, pull - _size - 6),
                    child: Center(
                      child: Opacity(
                        opacity: _refreshing ? 1 : progress,
                        child: Transform.scale(
                          scale: scale,
                          child: _Logo(
                            turns: turns,
                            progress: _refreshing ? 1 : progress,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  final double turns;
  final double progress;

  const _Logo({required this.turns, required this.progress});

  @override
  Widget build(BuildContext context) {
    const size = _GoldRefreshState._size;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: CustomPaint(
        // Gold ring fills up until letting go will refresh.
        painter: _RingPainter(progress),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Transform.rotate(
            angle: turns * 2 * math.pi,
            child: Image.asset(
              'assets/images/logo_gold.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.bakery_dining_rounded,
                color: AppColors.accent,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final rect = (Offset.zero & size).deflate(2);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      progress * 2 * math.pi,
      false,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
