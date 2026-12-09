import 'package:flutter/material.dart';

/// Forward step transition: the new page slides in from the end side and
/// fades in, the old one shifts slightly and fades out. Direction-aware (RTL).
class SlideFadeRoute<T> extends PageRouteBuilder<T> {
  final WidgetBuilder builder;

  SlideFadeRoute({required this.builder, super.settings})
      : super(
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (context, _, __) => builder(context),
          transitionsBuilder: (context, anim, secondary, child) {
            final rtl = Directionality.of(context) == TextDirection.rtl;
            final dir = rtl ? -1.0 : 1.0;
            final inCurve = CurvedAnimation(
              parent: anim,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            final outCurve = CurvedAnimation(
              parent: secondary,
              curve: Curves.easeOutCubic,
            );

            return SlideTransition(
              position: Tween<Offset>(
                begin: Offset(0.25 * dir, 0),
                end: Offset.zero,
              ).animate(inCurve),
              child: FadeTransition(
                opacity: inCurve,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset.zero,
                    end: Offset(-0.12 * dir, 0),
                  ).animate(outCurve),
                  child: FadeTransition(
                    opacity: Tween<double>(begin: 1, end: 0.4)
                        .animate(outCurve),
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
}
