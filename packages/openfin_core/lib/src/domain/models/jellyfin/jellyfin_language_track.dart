import 'package:meta/meta.dart';

/// Immutable normalized language track extracted from a Jellyfin `Audio` or
/// `Subtitle` media stream.
@immutable
final class JellyfinLanguageTrack {
  /// Creates an immutable [JellyfinLanguageTrack].
  const JellyfinLanguageTrack({
    required this.languageCode,
    this.displayTitle,
    this.isDefault = false,
  });

  /// Normalized lowercase ISO 639-1 or ISO 639-2 language code (for example
  /// `en`, `fr`, `ja`, `fre`, `eng`).
  final String languageCode;

  /// Optional human-readable stream title reported by Jellyfin (for example
  /// `French (Surround 5.1)` or `English (SDH)`).
  final String? displayTitle;

  /// Whether Jellyfin marked this language track as the default stream.
  final bool isDefault;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinLanguageTrack &&
        other.languageCode == languageCode &&
        other.displayTitle == displayTitle &&
        other.isDefault == isDefault;
  }

  @override
  int get hashCode => Object.hash(languageCode, displayTitle, isDefault);

  @override
  String toString() {
    return 'JellyfinLanguageTrack('
        'languageCode: $languageCode, '
        'displayTitle: $displayTitle, '
        'isDefault: $isDefault'
        ')';
  }
}
