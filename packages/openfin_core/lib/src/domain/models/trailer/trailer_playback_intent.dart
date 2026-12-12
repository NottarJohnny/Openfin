import 'package:meta/meta.dart';

import 'media_trailer_source.dart';

/// Typed navigation handoff payload passed to the top-level `/trailer` route
/// when the user activates the **Watch Trailer** action in Catalogue or
/// Library detail views.
@immutable
final class TrailerPlaybackIntent {
  /// Creates an immutable [TrailerPlaybackIntent].
  const TrailerPlaybackIntent({
    required this.mediaTitle,
    required this.trailer,
    this.backdropUrl,
  });

  /// Display title of the parent Movie or TV Series shown in the fullscreen
  /// trailer HUD.
  final String mediaTitle;

  /// Selected [MediaTrailerSource] to resolve and play in fullscreen with audio
  /// enabled.
  final MediaTrailerSource trailer;

  /// Optional static `16:9` backdrop image URL displayed behind loading or
  /// error states inside the fullscreen trailer player.
  final String? backdropUrl;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is TrailerPlaybackIntent &&
        other.mediaTitle == mediaTitle &&
        other.trailer == trailer &&
        other.backdropUrl == backdropUrl;
  }

  @override
  int get hashCode => Object.hash(mediaTitle, trailer, backdropUrl);

  @override
  String toString() {
    return 'TrailerPlaybackIntent('
        'mediaTitle: $mediaTitle, '
        'trailerId: ${trailer.id}, '
        'origin: ${trailer.origin}'
        ')';
  }
}
