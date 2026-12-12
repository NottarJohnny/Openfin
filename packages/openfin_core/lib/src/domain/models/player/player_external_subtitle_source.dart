import 'package:meta/meta.dart';

/// Immutable external subtitle file descriptor passed to
/// `OpenfinPlayerEngine.openMedia` or `setSubtitleTrack`.
@immutable
final class PlayerExternalSubtitleSource {
  /// Creates an immutable [PlayerExternalSubtitleSource].
  const PlayerExternalSubtitleSource({
    required this.id,
    required this.url,
    required this.title,
    this.languageCode,
    this.isTextSubtitle = true,
  });

  /// Stable identifier correlating this external subtitle with its Jellyfin
  /// stream index.
  final String id;

  /// Fully resolved HTTPS URL serving the external subtitle payload.
  final String url;

  /// Human-readable display label for the subtitle track.
  final String title;

  /// Optional ISO 639 language code.
  final String? languageCode;

  /// Whether this external subtitle is plain text (`SRT`/`VTT`) eligible for
  /// user appearance styling overrides.
  final bool isTextSubtitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerExternalSubtitleSource &&
        other.id == id &&
        other.url == url &&
        other.title == title &&
        other.languageCode == languageCode &&
        other.isTextSubtitle == isTextSubtitle;
  }

  @override
  int get hashCode => Object.hash(id, url, title, languageCode, isTextSubtitle);

  @override
  String toString() {
    return 'PlayerExternalSubtitleSource('
        'id: $id, '
        'title: $title, '
        'languageCode: $languageCode, '
        'isTextSubtitle: $isTextSubtitle'
        ')';
  }
}
