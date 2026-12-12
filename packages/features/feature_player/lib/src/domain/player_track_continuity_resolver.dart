import 'package:openfin_core/openfin_core.dart';

/// Pure-Dart resolver matching carried-over in-session audio and subtitle
/// language preferences when Auto-Play transitions seamlessly to the next
/// episode (`S01E01` → `S01E02`).
///
/// ### Continuity Rules
/// 1. **Audio**: If the user explicitly selected an audio language during the
///    session, prefer the first track in the next episode matching that ISO
///    language code (case-insensitive). Otherwise fall back to Jellyfin's
///    `defaultAudioStreamIndex` or the first available audio track.
/// 2. **Subtitles**:
///    - If the user explicitly turned subtitles **Off** during the session
///      (`explicitlyDisabledSubtitles == true`), keep subtitles off (`null`).
///    - If the user selected a subtitle language code, prefer a track matching
///      that language code (preferring non-forced unless the previous selection
///      was forced).
///    - Otherwise fall back to Jellyfin's `defaultSubtitleStreamIndex`.
abstract final class PlayerTrackContinuityResolver {
  /// Resolves the preferred Jellyfin audio stream index for [source].
  static int? resolveAudioStreamIndex({
    required JellyfinPlaybackSource source,
    String? preferredAudioLanguageCode,
  }) {
    final String? normalizedLanguage = _normalizeCode(
      preferredAudioLanguageCode,
    );
    if (normalizedLanguage != null) {
      for (final JellyfinMediaStreamTrack track in source.audioTracks) {
        if (_normalizeCode(track.languageCode) == normalizedLanguage) {
          return track.index;
        }
      }
    }
    if (source.defaultAudioStreamIndex != null) {
      return source.defaultAudioStreamIndex;
    }
    return source.audioTracks.isNotEmpty
        ? source.audioTracks.first.index
        : null;
  }

  /// Resolves the preferred Jellyfin subtitle stream index for [source], or
  /// `null` when subtitles should be Off.
  static int? resolveSubtitleStreamIndex({
    required JellyfinPlaybackSource source,
    String? preferredSubtitleLanguageCode,
    bool explicitlyDisabledSubtitles = false,
  }) {
    if (explicitlyDisabledSubtitles) {
      return null;
    }
    final String? normalizedLanguage = _normalizeCode(
      preferredSubtitleLanguageCode,
    );
    if (normalizedLanguage != null) {
      JellyfinMediaStreamTrack? fallbackMatch;
      for (final JellyfinMediaStreamTrack track in source.subtitleTracks) {
        if (_normalizeCode(track.languageCode) == normalizedLanguage) {
          if (!track.isForced) {
            return track.index;
          }
          fallbackMatch ??= track;
        }
      }
      if (fallbackMatch != null) {
        return fallbackMatch.index;
      }
    }
    return source.defaultSubtitleStreamIndex;
  }

  static String? _normalizeCode(String? rawCode) {
    if (rawCode == null) {
      return null;
    }
    final String normalized = rawCode.trim().toLowerCase();
    return normalized.isEmpty ? null : normalized;
  }
}
