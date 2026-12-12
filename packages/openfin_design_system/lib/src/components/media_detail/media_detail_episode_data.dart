import 'package:material_ui/material_ui.dart';

import '../controls/glass_popover_menu_item_data.dart';
import 'media_detail_version_selector_data.dart';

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
    this.moreActionsTooltip,
    this.menuActions = const <GlassPopoverMenuItemData>[],
    this.isActionLoading = false,
    this.versionSelector,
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

  /// Optional episode plot description rendered full-width with collapsible
  /// clamping.
  final String? overview;

  /// Whether this episode is marked watched (Jellyfin).
  final bool isWatched;

  /// Optional normalized playback progress (`0.0 < value < 1.0`) rendered as a
  /// bottom overlay progress bar on the `16:9` thumbnail.
  final double? progressFraction;

  /// Whether the centered Play/Resume thumbnail overlay should be shown for
  /// this episode (omitted on unreleased episodes, Seerr, and when playback
  /// is disabled).
  final bool canWatch;

  /// Localized tooltip and semantics label for the Play/Resume thumbnail
  /// overlay.
  final String? watchTooltip;

  /// Callback invoked when the user taps the playable thumbnail, or `null`
  /// when playback is unavailable.
  final VoidCallback? onWatchPressed;

  /// Localized tooltip for the trailing overflow (`⋮`) button.
  final String? moreActionsTooltip;

  /// Optional secondary actions rendered inside the Liquid Glass anchored
  /// popover menu (for example *Mark as watched / unwatched* and *Restart from
  /// beginning* on Jellyfin). When empty, both the trailing `⋮` button and
  /// card long-press menu trigger are omitted (Seerr).
  final List<GlassPopoverMenuItemData> menuActions;

  /// Displays a compact loading indicator on the trailing `⋮` button and
  /// prevents duplicate menu activations while an episode mutation is in
  /// flight.
  final bool isActionLoading;

  /// Optional compact pre-launch version selector displayed when an episode
  /// exposes multiple Jellyfin `MediaSources` and playback is enabled.
  final MediaDetailVersionSelectorData? versionSelector;
}
