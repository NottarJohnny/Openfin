import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';

/// Pure-UI descriptor for the single prominent labeled primary CTA rendered in
/// `MediaDetailActionBarWidget` (for example `Watch`, `Resume`, `Request`,
/// `Requested`, `Request Missing Seasons`, or `Open on Jellyfin`).
@immutable
final class MediaDetailActionData {
  /// Creates an immutable [MediaDetailActionData].
  const MediaDetailActionData({
    required this.label,
    this.icon,
    this.onPressed,
    this.variant = GlassButtonVariant.primary,
    this.isLoading = false,
    this.isEnabled = true,
  });

  /// Localized button label.
  final String label;

  /// Optional leading icon displayed beside [label].
  final IconData? icon;

  /// Callback invoked when the button is tapped while enabled and not loading.
  final VoidCallback? onPressed;

  /// Visual emphasis variant of the button.
  final GlassButtonVariant variant;

  /// Shows a compact loading indicator and suppresses taps while `true`.
  final bool isLoading;

  /// Controls whether the button is interactive when [onPressed] is non-null.
  final bool isEnabled;
}
