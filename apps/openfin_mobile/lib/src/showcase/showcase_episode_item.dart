import 'package:flutter/foundation.dart';

/// Immutable curated episode entry displayed inside the `Series` showcase
/// Detail pane.
@immutable
final class ShowcaseEpisodeItem {
  /// Creates a [ShowcaseEpisodeItem].
  const ShowcaseEpisodeItem({
    required this.id,
    required this.episodeCode,
    required this.title,
    required this.durationLabel,
    required this.watchProgress,
  });

  /// Stable episode identifier.
  final String id;

  /// Localized episode code (for example, `S01E01`).
  final String episodeCode;

  /// Localized episode title.
  final String title;

  /// Localized runtime label (for example, `52m` or `52 min`).
  final String durationLabel;

  /// Watch completion fraction between `0.0` and `1.0`.
  final double watchProgress;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ShowcaseEpisodeItem &&
        other.id == id &&
        other.episodeCode == episodeCode &&
        other.title == title &&
        other.durationLabel == durationLabel &&
        other.watchProgress == watchProgress;
  }

  @override
  int get hashCode =>
      Object.hash(id, episodeCode, title, durationLabel, watchProgress);
}
