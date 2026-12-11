import 'package:material_ui/material_ui.dart';

/// Pure-UI descriptor for a single Episode card rendered inside
/// `MediaDetailEpisodeCardWidget`.
@immutable
final class MediaDetailEpisodeData {
  /// Creates an immutable [MediaDetailEpisodeData].
  const MediaDetailEpisodeData({
    required this.episodeKey,
    required this.episodeNumberLabel,
    required this.title,
    required this.seeMoreLabel,
    required this.seeLessLabel,
    this.thumbnailUrl,
    this.durationLabel,
    this.airDateLabel,
    this.upcomingBadgeLabel,
    this.overview,
    this.isWatched = false,
    this.progressFraction,
    this.canWatch = false,
    this.watchTooltip,
    this.onWatchPressed,
    this.watchedTooltip,
    this.onToggleWatchedPressed,
    this.isTogglingWatched = false,
  });

  /// Stable unique key for list diffing and collapsible synopsis state.
  final String episodeKey;

  /// Formatted episode number badge/prefix (for example `E01`).
  final String episodeNumberLabel;

  /// Episode display title.
  final String title;

  /// Localized expand label forwarded to `CollapsibleSynopsisTextWidget`.
  final String seeMoreLabel;

  /// Localized collapse label forwarded to `CollapsibleSynopsisTextWidget`.
  final String seeLessLabel;

  /// Optional `16:9` episode still image URL.
  final String? thumbnailUrl;

  /// Optional formatted episode duration (omitted cleanly when absent on
  /// Seerr).
  final String? durationLabel;

  /// Optional formatted air date string.
  final String? airDateLabel;

  /// Optional localized *"Upcoming"* badge displayed for future air dates.
  final String? upcomingBadgeLabel;

  /// Optional episode plot description rendered with collapsible clamping.
  final String? overview;

  /// Whether this episode is marked watched (Jellyfin).
  final bool isWatched;

  /// Optional normalized playback progress (`0.0 < value < 1.0`) rendered as a
  /// bottom overlay progress bar on the `16:9` thumbnail.
  final double? progressFraction;

  /// Whether the Watch icon button should be shown for this episode.
  final bool canWatch;

  /// Localized tooltip for the Watch icon button.
  final String? watchTooltip;

  /// Callback invoked when the user taps Watch, or `null` when disabled (for
  /// example on unreleased episodes).
  final VoidCallback? onWatchPressed;

  /// Localized tooltip for the Toggle Watched icon button (Jellyfin).
  final String? watchedTooltip;

  /// Callback invoked when toggling watched state (Jellyfin). When `null`,
  /// the watched toggle button is omitted (Seerr).
  final VoidCallback? onToggleWatchedPressed;

  /// Displays an inline spinner on the watched toggle while mutating.
  final bool isTogglingWatched;
}
