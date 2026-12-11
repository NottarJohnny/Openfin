import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';

/// Pure-UI descriptor for an icon-only secondary action button rendered inside
/// `MediaDetailActionBarWidget` (Favorite, Watched, Restart, Cancel Request,
/// Remove Media / Request Removal).
@immutable
final class MediaDetailSecondaryActionData {
  /// Creates an immutable [MediaDetailSecondaryActionData].
  const MediaDetailSecondaryActionData({
    required this.tooltip,
    required this.icon,
    this.onPressed,
    this.isActive = false,
    this.isLoading = false,
    this.tone = GlassStatusTone.neutral,
  });

  /// Localized accessibility tooltip and semantic label.
  final String tooltip;

  /// Icon displayed inside the secondary action button.
  final IconData icon;

  /// Callback invoked when tapped, or `null` to render disabled.
  final VoidCallback? onPressed;

  /// Highlights the button in its active state (for example favorited or
  /// marked watched).
  final bool isActive;

  /// Displays an inline loading spinner while an async mutation is in flight.
  final bool isLoading;

  /// Semantic Glass tone (for example [GlassStatusTone.danger] for removal).
  final GlassStatusTone tone;
}
