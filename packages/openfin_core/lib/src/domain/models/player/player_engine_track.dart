import 'package:meta/meta.dart';

/// Immutable audio or subtitle track exposed directly by an
/// `OpenfinPlayerEngine` backend (for example `libmpv` / `media_kit`).
@immutable
final class PlayerEngineTrack {
  /// Creates an immutable [PlayerEngineTrack].
  const PlayerEngineTrack({
    required this.id,
    this.title,
    this.languageCode,
    this.codec,
    this.isExternal = false,
  });

  /// Engine-native track identifier (for example `'1'`, `'auto'`, `'no'`).
  final String id;

  /// Optional human-readable track title reported by the container or engine.
  final String? title;

  /// Optional ISO 639 language code reported by the engine.
  final String? languageCode;

  /// Optional codec identifier reported by the engine.
  final String? codec;

  /// Whether this track was loaded from an external URI.
  final bool isExternal;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerEngineTrack &&
        other.id == id &&
        other.title == title &&
        other.languageCode == languageCode &&
        other.codec == codec &&
        other.isExternal == isExternal;
  }

  @override
  int get hashCode => Object.hash(id, title, languageCode, codec, isExternal);

  @override
  String toString() {
    return 'PlayerEngineTrack('
        'id: $id, '
        'title: $title, '
        'languageCode: $languageCode, '
        'codec: $codec, '
        'isExternal: $isExternal'
        ')';
  }
}
