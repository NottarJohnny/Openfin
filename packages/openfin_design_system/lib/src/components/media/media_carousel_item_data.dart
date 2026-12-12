import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';

/// Immutable pure-UI data model representing a single media item displayed
/// inside any `MediaCarousel` variant.
///
/// Decouples visual carousel widgets in `openfin_design_system` from Jellyfin,
/// Seerr, and `openfin_core` domain entities so every variant consumes the
/// exact same presentation payload.
@immutable
final class MediaCarouselItemData {
  /// Creates an immutable [MediaCarouselItemData].
  const MediaCarouselItemData({
    required this.id,
    required this.title,
    this.subtitle,
    this.ratingLabel,
    this.badgeLabel,
    this.badgeTone = GlassStatusTone.neutral,
    this.imageUrl,
    this.backdropImageUrl,
    this.fallbackAccentColor,
    this.fallbackIcon = Icons.movie_outlined,
    this.semanticLabel,
  });

  /// Stable unique identifier of the media item (used for widget keys and
  /// selection callbacks).
  final String id;

  /// Primary localized media title.
  final String title;

  /// Optional supporting metadata line (e.g., release year and genre).
  final String? subtitle;

  /// Optional formatted rating text rendered in the top-left pill of full-bleed
  /// poster cards (for example, `8.4`).
  final String? ratingLabel;

  /// Optional compact status pill label (e.g., Available, Requested, 4K HDR).
  final String? badgeLabel;

  /// Semantic tone styling [badgeLabel].
  final GlassStatusTone badgeTone;

  /// Optional remote artwork URL (typically a `2:3` poster). When `null`,
  /// blank, or unreachable offline, `MediaArtworkSurfaceWidget` renders a
  /// calibrated themed Glass gradient placeholder instead.
  final String? imageUrl;

  /// Optional remote widescreen `16:9` backdrop artwork URL preferred by
  /// `MediaSpotlightBackdropCardWidget`. Falls back to [imageUrl] via
  /// [effectiveBackdropImageUrl] when omitted or blank.
  final String? backdropImageUrl;

  /// Resolves the best available widescreen image URL for `16:9` spotlight
  /// cards, preferring [backdropImageUrl] and falling back to [imageUrl].
  String? get effectiveBackdropImageUrl {
    if (backdropImageUrl != null && backdropImageUrl!.trim().isNotEmpty) {
      return backdropImageUrl;
    }
    return imageUrl;
  }

  /// Optional accent color tinting the offline/placeholder artwork gradient.
  final Color? fallbackAccentColor;

  /// Icon centered inside the placeholder artwork surface when no remote image
  /// is available.
  final IconData fallbackIcon;

  /// Optional explicit accessibility label overriding the default composite
  /// label derived from [title], [subtitle], and [badgeLabel].
  final String? semanticLabel;

  /// Effective accessibility label announced by screen readers.
  String get effectiveSemanticLabel {
    if (semanticLabel != null && semanticLabel!.trim().isNotEmpty) {
      return semanticLabel!;
    }
    final List<String> labelSegments = <String>[
      title,
      if (subtitle != null && subtitle!.trim().isNotEmpty) subtitle!,
      if (badgeLabel != null && badgeLabel!.trim().isNotEmpty) badgeLabel!,
    ];
    return labelSegments.join(', ');
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaCarouselItemData &&
        other.id == id &&
        other.title == title &&
        other.subtitle == subtitle &&
        other.ratingLabel == ratingLabel &&
        other.badgeLabel == badgeLabel &&
        other.badgeTone == badgeTone &&
        other.imageUrl == imageUrl &&
        other.backdropImageUrl == backdropImageUrl &&
        other.fallbackAccentColor == fallbackAccentColor &&
        other.fallbackIcon == fallbackIcon &&
        other.semanticLabel == semanticLabel;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    ratingLabel,
    badgeLabel,
    badgeTone,
    imageUrl,
    backdropImageUrl,
    fallbackAccentColor,
    fallbackIcon,
    semanticLabel,
  );

  @override
  String toString() {
    return 'MediaCarouselItemData('
        'id: $id, '
        'title: $title, '
        'subtitle: $subtitle, '
        'badgeLabel: $badgeLabel'
        ')';
  }
}
