import 'package:meta/meta.dart';

/// Immutable user display preferences governing the visibility of the 10
/// metadata pill families and 3 Extended Metadata & Credits sections rendered
/// inside Openfin's unified Media Detail view.
///
/// All 13 toggles default to `true` so new installations display the complete
/// metadata and credits suite out of the box. Audio languages
/// ([showAudioLanguages]) and subtitle languages ([showSubtitleLanguages]) are
/// deliberately modeled as strictly independent booleans so users can hide one
/// without affecting the other.
@immutable
final class MediaDetailDisplayPreferences {
  /// Creates an immutable [MediaDetailDisplayPreferences].
  const MediaDetailDisplayPreferences({
    this.showReleaseYear = true,
    this.showRuntimeOrSeasons = true,
    this.showRating = true,
    this.showContentRating = true,
    this.showStatus = true,
    this.showGenres = true,
    this.showVideoQuality = true,
    this.showAudioQuality = true,
    this.showAudioLanguages = true,
    this.showSubtitleLanguages = true,
    this.showCreditsCrew = true,
    this.showCreditsStudios = true,
    this.showCreditsCast = true,
  });

  /// Canonical default preferences with all 13 pill and credits toggles
  /// enabled.
  static const MediaDetailDisplayPreferences defaults =
      MediaDetailDisplayPreferences();

  /// Whether to show the release year (movies) or premiere–end year range
  /// (series) pill.
  final bool showReleaseYear;

  /// Whether to show the runtime (movies) or season count & average episode
  /// duration (series) pill.
  final bool showRuntimeOrSeasons;

  /// Whether to show the community / TMDB rating pill.
  final bool showRating;

  /// Whether to show the content rating / age certification pill (for example
  /// `PG-13`, `TV-MA`, `12+`).
  final bool showContentRating;

  /// Whether to show the contextual status pill (series broadcast status,
  /// Jellyfin watched/unplayed status, or Seerr availability + cross-check).
  final bool showStatus;

  /// Whether to show the dedicated genres pill row.
  final bool showGenres;

  /// Whether to show Jellyfin video quality badges (resolution, HDR/DV, codec).
  final bool showVideoQuality;

  /// Whether to show Jellyfin audio quality badges (format, channel layout).
  final bool showAudioQuality;

  /// Whether to show the audio language pill group (flag + language code).
  final bool showAudioLanguages;

  /// Whether to show the subtitle language pill group (subtitle icon + flag +
  /// language code), kept strictly separate from [showAudioLanguages].
  final bool showSubtitleLanguages;

  /// Whether to show Directors / Creators and Writers rows inside Key Credits.
  final bool showCreditsCrew;

  /// Whether to show Studios / Networks rows inside Key Credits.
  final bool showCreditsStudios;

  /// Whether to show the horizontal Cast rail below Key Credits.
  final bool showCreditsCast;

  /// Returns a copy of these preferences with the specified toggles updated.
  MediaDetailDisplayPreferences copyWith({
    bool? showReleaseYear,
    bool? showRuntimeOrSeasons,
    bool? showRating,
    bool? showContentRating,
    bool? showStatus,
    bool? showGenres,
    bool? showVideoQuality,
    bool? showAudioQuality,
    bool? showAudioLanguages,
    bool? showSubtitleLanguages,
    bool? showCreditsCrew,
    bool? showCreditsStudios,
    bool? showCreditsCast,
  }) {
    return MediaDetailDisplayPreferences(
      showReleaseYear: showReleaseYear ?? this.showReleaseYear,
      showRuntimeOrSeasons: showRuntimeOrSeasons ?? this.showRuntimeOrSeasons,
      showRating: showRating ?? this.showRating,
      showContentRating: showContentRating ?? this.showContentRating,
      showStatus: showStatus ?? this.showStatus,
      showGenres: showGenres ?? this.showGenres,
      showVideoQuality: showVideoQuality ?? this.showVideoQuality,
      showAudioQuality: showAudioQuality ?? this.showAudioQuality,
      showAudioLanguages: showAudioLanguages ?? this.showAudioLanguages,
      showSubtitleLanguages:
          showSubtitleLanguages ?? this.showSubtitleLanguages,
      showCreditsCrew: showCreditsCrew ?? this.showCreditsCrew,
      showCreditsStudios: showCreditsStudios ?? this.showCreditsStudios,
      showCreditsCast: showCreditsCast ?? this.showCreditsCast,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailDisplayPreferences &&
        other.showReleaseYear == showReleaseYear &&
        other.showRuntimeOrSeasons == showRuntimeOrSeasons &&
        other.showRating == showRating &&
        other.showContentRating == showContentRating &&
        other.showStatus == showStatus &&
        other.showGenres == showGenres &&
        other.showVideoQuality == showVideoQuality &&
        other.showAudioQuality == showAudioQuality &&
        other.showAudioLanguages == showAudioLanguages &&
        other.showSubtitleLanguages == showSubtitleLanguages &&
        other.showCreditsCrew == showCreditsCrew &&
        other.showCreditsStudios == showCreditsStudios &&
        other.showCreditsCast == showCreditsCast;
  }

  @override
  int get hashCode => Object.hash(
    showReleaseYear,
    showRuntimeOrSeasons,
    showRating,
    showContentRating,
    showStatus,
    showGenres,
    showVideoQuality,
    showAudioQuality,
    showAudioLanguages,
    showSubtitleLanguages,
    showCreditsCrew,
    showCreditsStudios,
    showCreditsCast,
  );

  @override
  String toString() {
    return 'MediaDetailDisplayPreferences('
        'showReleaseYear: $showReleaseYear, '
        'showRuntimeOrSeasons: $showRuntimeOrSeasons, '
        'showRating: $showRating, '
        'showContentRating: $showContentRating, '
        'showStatus: $showStatus, '
        'showGenres: $showGenres, '
        'showVideoQuality: $showVideoQuality, '
        'showAudioQuality: $showAudioQuality, '
        'showAudioLanguages: $showAudioLanguages, '
        'showSubtitleLanguages: $showSubtitleLanguages, '
        'showCreditsCrew: $showCreditsCrew, '
        'showCreditsStudios: $showCreditsStudios, '
        'showCreditsCast: $showCreditsCast'
        ')';
  }
}
