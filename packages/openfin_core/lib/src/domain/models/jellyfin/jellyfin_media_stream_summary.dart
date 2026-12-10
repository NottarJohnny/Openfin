import 'package:meta/meta.dart';

import 'jellyfin_audio_quality_info.dart';
import 'jellyfin_language_track.dart';
import 'jellyfin_video_quality_info.dart';

/// Immutable aggregated technical stream metadata parsed from a Jellyfin
/// item's `MediaSources[].MediaStreams[]`.
///
/// Audio languages ([audioLanguages]) and subtitle languages
/// ([subtitleLanguages]) are intentionally maintained as distinct lists so the
/// UI can render and toggle them independently.
@immutable
final class JellyfinMediaStreamSummary {
  /// Creates an immutable [JellyfinMediaStreamSummary].
  JellyfinMediaStreamSummary({
    this.videoQuality,
    this.audioQuality,
    Iterable<JellyfinLanguageTrack> audioLanguages =
        const <JellyfinLanguageTrack>[],
    Iterable<JellyfinLanguageTrack> subtitleLanguages =
        const <JellyfinLanguageTrack>[],
  }) : audioLanguages = List<JellyfinLanguageTrack>.unmodifiable(
         audioLanguages,
       ),
       subtitleLanguages = List<JellyfinLanguageTrack>.unmodifiable(
         subtitleLanguages,
       );

  /// Empty summary returned when a Jellyfin item exposes no `MediaStreams`
  /// (for example a TV series root item before episode inspection).
  static final JellyfinMediaStreamSummary empty = JellyfinMediaStreamSummary();

  /// Optional parsed video quality badges (`4K`, `DV`, `HEVC`, etc.).
  final JellyfinVideoQualityInfo? videoQuality;

  /// Optional parsed audio quality badges (`Dolby Atmos`, `5.1`, etc.).
  final JellyfinAudioQualityInfo? audioQuality;

  /// Unmodifiable deduplicated list of available audio language tracks.
  final List<JellyfinLanguageTrack> audioLanguages;

  /// Unmodifiable deduplicated list of available subtitle language tracks.
  final List<JellyfinLanguageTrack> subtitleLanguages;

  /// Returns `true` when at least one stream quality or language track exists.
  bool get hasAnyMetadata =>
      (videoQuality?.hasAnyBadge ?? false) ||
      (audioQuality?.hasAnyBadge ?? false) ||
      audioLanguages.isNotEmpty ||
      subtitleLanguages.isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaStreamSummary &&
        other.videoQuality == videoQuality &&
        other.audioQuality == audioQuality &&
        _areTrackListsEqual(other.audioLanguages, audioLanguages) &&
        _areTrackListsEqual(other.subtitleLanguages, subtitleLanguages);
  }

  @override
  int get hashCode => Object.hash(
    videoQuality,
    audioQuality,
    Object.hashAll(audioLanguages),
    Object.hashAll(subtitleLanguages),
  );

  @override
  String toString() {
    return 'JellyfinMediaStreamSummary('
        'videoQuality: $videoQuality, '
        'audioQuality: $audioQuality, '
        'audioLanguagesCount: ${audioLanguages.length}, '
        'subtitleLanguagesCount: ${subtitleLanguages.length}'
        ')';
  }

  static bool _areTrackListsEqual(
    List<JellyfinLanguageTrack> first,
    List<JellyfinLanguageTrack> second,
  ) {
    if (first.length != second.length) {
      return false;
    }
    for (int trackIndex = 0; trackIndex < first.length; trackIndex += 1) {
      if (first[trackIndex] != second[trackIndex]) {
        return false;
      }
    }
    return true;
  }
}
