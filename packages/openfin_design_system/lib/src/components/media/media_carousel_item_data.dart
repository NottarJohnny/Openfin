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
    this.badgeLabel,
    this.badgeTone = GlassStatusTone.neutral,
    this.imageUrl,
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

  /// Optional compact status pill label (e.g., Available, Requested, 4K HDR).
  final String? badgeLabel;

  /// Semantic tone styling [badgeLabel].
  final GlassStatusTone badgeTone;

  /// Optional remote artwork URL. When `null`, blank, or unreachable offline,
  /// `MediaArtworkSurfaceWidget` renders a calibrated themed Glass gradient
  /// placeholder instead.
  final String? imageUrl;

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
        other.badgeLabel == badgeLabel &&
        other.badgeTone == badgeTone &&
        other.imageUrl == imageUrl &&
        other.fallbackAccentColor == fallbackAccentColor &&
        other.fallbackIcon == fallbackIcon &&
        other.semanticLabel == semanticLabel;
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    subtitle,
    badgeLabel,
    badgeTone,
    imageUrl,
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
