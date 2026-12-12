import 'package:media_kit/media_kit.dart';
import 'package:openfin_core/openfin_core.dart';

/// Maps `media_kit` [AudioTrack] and [SubtitleTrack] descriptors to Openfin's
/// pure-Dart [PlayerEngineTrack] domain models and filters out synthetic
/// sentinel tracks (`auto`, `no`).
abstract final class MediaKitTrackMapper {
  static const String _autoTrackId = 'auto';
  static const String _noTrackId = 'no';

  /// Converts a list of `media_kit` [AudioTrack] items into domain
  /// [PlayerEngineTrack] entries, excluding synthetic `auto` and `no` entries.
  static List<PlayerEngineTrack> mapAudioTracks(Iterable<AudioTrack> tracks) {
    return <PlayerEngineTrack>[
      for (final AudioTrack track in tracks)
        if (!_isSentinelTrackId(track.id))
          PlayerEngineTrack(
            id: track.id,
            title: _normalizeOptionalText(track.title),
            languageCode: _normalizeOptionalText(track.language),
            codec: _normalizeOptionalText(track.codec),
            isExternal: track.uri,
          ),
    ];
  }

  /// Converts a list of `media_kit` [SubtitleTrack] items into domain
  /// [PlayerEngineTrack] entries, excluding synthetic `auto` and `no` entries.
  static List<PlayerEngineTrack> mapSubtitleTracks(
    Iterable<SubtitleTrack> tracks,
  ) {
    return <PlayerEngineTrack>[
      for (final SubtitleTrack track in tracks)
        if (!_isSentinelTrackId(track.id))
          PlayerEngineTrack(
            id: track.id,
            title: _normalizeOptionalText(track.title),
            languageCode: _normalizeOptionalText(track.language),
            codec: _normalizeOptionalText(track.codec),
            isExternal: track.uri || track.data,
          ),
    ];
  }

  /// Resolves the active track ID from a `media_kit` track, returning `null`
  /// when the track is a synthetic `no` or `auto` sentinel.
  static String? resolveActiveTrackId(String? rawTrackId) {
    if (rawTrackId == null || _isSentinelTrackId(rawTrackId)) {
      return null;
    }
    final String trimmed = rawTrackId.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static bool _isSentinelTrackId(String trackId) {
    final String normalized = trackId.trim().toLowerCase();
    return normalized.isEmpty ||
        normalized == _autoTrackId ||
        normalized == _noTrackId;
  }

  static String? _normalizeOptionalText(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    final String trimmed = rawValue.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
