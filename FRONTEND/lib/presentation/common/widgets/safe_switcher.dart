import 'package:material_ui/material_ui.dart';

/// [AnimatedSwitcher] that never crashes on fast toggles.
///
/// The stock widget throws "Duplicate keys found" when a child comes back
/// (same key) while its old copy is still fading out — e.g. the cart going
/// loading → idle → loading while items are deleted quickly, or a quantity
/// going 1 → 2 → 1 on fast taps. Here every change gets a fresh key, so the
/// outgoing copies can never clash with the new one.
class SafeSwitcher extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration? reverseDuration;
  final Curve switchInCurve;
  final Curve switchOutCurve;
  final AnimatedSwitcherTransitionBuilder transitionBuilder;
  final AnimatedSwitcherLayoutBuilder layoutBuilder;

  const SafeSwitcher({
    super.key,
    required this.child,
    required this.duration,
    this.reverseDuration,
    this.switchInCurve = Curves.linear,
    this.switchOutCurve = Curves.linear,
    this.transitionBuilder = AnimatedSwitcher.defaultTransitionBuilder,
    this.layoutBuilder = AnimatedSwitcher.defaultLayoutBuilder,
  });

  @override
  State<SafeSwitcher> createState() => _SafeSwitcherState();
}

class _SafeSwitcherState extends State<SafeSwitcher> {
  int _generation = 0;

  @override
  void didUpdateWidget(SafeSwitcher old) {
    super.didUpdateWidget(old);
    // Same rule AnimatedSwitcher uses to decide "this is a new child".
    if (!Widget.canUpdate(old.child, widget.child)) _generation++;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: widget.duration,
      reverseDuration: widget.reverseDuration,
      switchInCurve: widget.switchInCurve,
      switchOutCurve: widget.switchOutCurve,
      transitionBuilder: widget.transitionBuilder,
      layoutBuilder: widget.layoutBuilder,
      child: KeyedSubtree(key: ValueKey(_generation), child: widget.child),
    );
  }
}
