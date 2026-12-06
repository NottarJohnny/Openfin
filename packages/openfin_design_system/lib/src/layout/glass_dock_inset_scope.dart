import 'package:material_ui/material_ui.dart';

/// [InheritedWidget] publishing the total bottom clearance (in logical pixels)
/// occupied by `FloatingGlassDockWidget` plus its safe-area margin and extra
/// scroll breathing room.
///
/// Scrollable lists and detail views read `context.openfinDockBottomInset` so
/// their final items and action buttons never stay hidden behind the floating
/// dock.
final class GlassDockInsetScope extends InheritedWidget {
  /// Creates a [GlassDockInsetScope].
  const GlassDockInsetScope({
    required this.bottomInset,
    required super.child,
    super.key,
  });

  /// Bottom clearance in logical pixels that scrollable content should reserve.
  final double bottomInset;

  /// Returns the nearest ancestor [bottomInset], or `0.0` when no
  /// [GlassDockInsetScope] is present in [context].
  static double of(BuildContext context) {
    final GlassDockInsetScope? scope = context
        .dependOnInheritedWidgetOfExactType<GlassDockInsetScope>();
    return scope?.bottomInset ?? 0.0;
  }

  @override
  bool updateShouldNotify(GlassDockInsetScope oldWidget) {
    return oldWidget.bottomInset != bottomInset;
  }
}
