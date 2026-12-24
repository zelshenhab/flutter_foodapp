import 'package:material_ui/material_ui.dart';

/// Forward step to a new page. Uses the app-wide page transition from the
/// theme (same slide as every other page, with the iOS swipe-back gesture).
class SlideFadeRoute<T> extends MaterialPageRoute<T> {
  SlideFadeRoute({required super.builder, super.settings});
}
