import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';

/// Pure-UI descriptor for a single Season pill inside
/// `MediaDetailSeasonPillRailWidget`.
@immutable
final class MediaDetailSeasonData {
  /// Creates an immutable [MediaDetailSeasonData].
  const MediaDetailSeasonData({
    required this.seasonNumber,
    required this.label,
    required this.isSelected,
    required this.onSelected,
    this.isWatched = false,
    this.availabilityDotTone,
  });

  /// Numeric season number (`0` for Specials).
  final int seasonNumber;

  /// Localized season pill label (for example `Season 1` or `Specials`).
  final String label;

  /// Whether this season is currently active in the episodes list.
  final bool isSelected;

  /// Callback invoked when the user taps this season pill.
  final VoidCallback onSelected;

  /// Displays a compact watched checkmark indicator when `true` (Jellyfin).
  final bool isWatched;

  /// Optional semantic dot tone indicating Seerr season availability status.
  final GlassStatusTone? availabilityDotTone;
}
