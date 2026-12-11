import 'package:material_ui/material_ui.dart';

/// Pure-UI descriptor for an audio or subtitle language pill rendered inside
/// Openfin's unified Media Detail view.
///
/// When [isSubtitle] is `true`, `MediaDetailLanguagePillWidget` displays a
/// dedicated closed-caption icon alongside the flag and language code so
/// subtitle tracks remain visually distinct from audio tracks.
@immutable
final class MediaDetailLanguagePillData {
  /// Creates an immutable [MediaDetailLanguagePillData].
  const MediaDetailLanguagePillData({
    required this.languageCode,
    required this.semanticsLabel,
    this.isSubtitle = false,
  });

  /// ISO 639-1 or ISO 639-2 language code (for example `fr`, `en`, `ja`).
  final String languageCode;

  /// Localized screen-reader label describing the language and track category.
  final String semanticsLabel;

  /// Whether this pill represents a subtitle track (`true`) or an audio track
  /// (`false`).
  final bool isSubtitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailLanguagePillData &&
        other.languageCode == languageCode &&
        other.semanticsLabel == semanticsLabel &&
        other.isSubtitle == isSubtitle;
  }

  @override
  int get hashCode => Object.hash(languageCode, semanticsLabel, isSubtitle);
}
