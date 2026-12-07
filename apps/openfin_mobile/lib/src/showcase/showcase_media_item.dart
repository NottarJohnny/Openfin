import 'package:material_ui/material_ui.dart';

import 'showcase_episode_item.dart';
import 'showcase_media_status.dart';

/// Immutable curated showcase entry powering the `Catalogue`, `Movies`, and
/// `Series` Master-Detail preview tabs.
@immutable
final class ShowcaseMediaItem {
  /// Creates a [ShowcaseMediaItem].
  const ShowcaseMediaItem({
    required this.id,
    required this.title,
    required this.metadataLine,
    required this.synopsis,
    required this.status,
    required this.specBadges,
    required this.primaryArtworkColor,
    required this.secondaryArtworkColor,
    required this.tertiaryArtworkColor,
    required this.icon,
    this.watchProgress,
    this.episodes = const <ShowcaseEpisodeItem>[],
  });

  /// Stable curated item identifier.
  final String id;

  /// Localized media title.
  final String title;

  /// Localized metadata summary (year, genre or seasons, runtime).
  final String metadataLine;

  /// Localized story synopsis displayed inside the Detail pane.
  final String synopsis;

  /// Default availability or playback status.
  final ShowcaseMediaStatus status;

  /// Localized technical specification badges (such as `4K HDR`, `Dolby Atmos`).
  final List<String> specBadges;

  /// Primary cinema artwork color driving hero header and subtle ambient glow.
  final Color primaryArtworkColor;

  /// Secondary cinema artwork color harmonizing the hero header gradient.
  final Color secondaryArtworkColor;

  /// Tertiary cinema artwork color balancing the lower ambient backdrop glow.
  final Color tertiaryArtworkColor;

  /// Representative media glyph rendered inside artwork thumbnails.
  final IconData icon;

  /// Optional watch completion fraction (`0.0..1.0`) for Movies and Series.
  final double? watchProgress;

  /// Optional episode list populated for `Series` showcase entries.
  final List<ShowcaseEpisodeItem> episodes;
}
