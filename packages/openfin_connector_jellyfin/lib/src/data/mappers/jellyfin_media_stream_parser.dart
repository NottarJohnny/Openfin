import 'dart:collection';

import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_media_stream_dto.dart';

/// Parses raw [JellyfinMediaStreamDto] entries from Jellyfin's `MediaStreams`
/// into an immutable [JellyfinMediaStreamSummary] containing video quality,
/// primary audio quality, and independently deduplicated audio and subtitle
/// language tracks.
abstract final class JellyfinMediaStreamParser {
  static const String _videoStreamType = 'video';
  static const String _audioStreamType = 'audio';
  static const String _subtitleStreamType = 'subtitle';

  static const Set<String> _ignoredLanguageCodes = <String>{
    'und',
    'unknown',
    'unk',
    'none',
    'zxx',
  };

  /// Parses [streams] into a [JellyfinMediaStreamSummary].
  ///
  /// Returns [JellyfinMediaStreamSummary.empty] when [streams] is empty or
  /// contains no recognizable `Video`, `Audio`, or `Subtitle` tracks.
  static JellyfinMediaStreamSummary parse(
    Iterable<JellyfinMediaStreamDto> streams,
  ) {
    final List<JellyfinMediaStreamDto> videoStreams =
        <JellyfinMediaStreamDto>[];
    final List<JellyfinMediaStreamDto> audioStreams =
        <JellyfinMediaStreamDto>[];
    final List<JellyfinMediaStreamDto> subtitleStreams =
        <JellyfinMediaStreamDto>[];

    for (final JellyfinMediaStreamDto stream in streams) {
      final String normalizedType = stream.type.trim().toLowerCase();
      if (normalizedType == _videoStreamType) {
        videoStreams.add(stream);
      } else if (normalizedType == _audioStreamType) {
        audioStreams.add(stream);
      } else if (normalizedType == _subtitleStreamType) {
        subtitleStreams.add(stream);
      }
    }

    if (videoStreams.isEmpty &&
        audioStreams.isEmpty &&
        subtitleStreams.isEmpty) {
      return JellyfinMediaStreamSummary.empty;
    }

    final JellyfinVideoQualityInfo? videoQuality = _parsePrimaryVideoQuality(
      videoStreams,
    );
    final JellyfinAudioQualityInfo? audioQuality = _parsePrimaryAudioQuality(
      audioStreams,
    );

    // WHY: Audio and subtitle languages are collected and deduplicated in two
    // completely independent maps so that a language present in audio tracks
    // (for example `en`) never suppresses or collides with the same language in
    // subtitle tracks, allowing the UI to display and toggle Audio Languages
    // and Subtitle Languages as separate pill families.
    final List<JellyfinLanguageTrack> audioLanguages =
        _deduplicateLanguageTracks(audioStreams);
    final List<JellyfinLanguageTrack> subtitleLanguages =
        _deduplicateLanguageTracks(subtitleStreams);

    return JellyfinMediaStreamSummary(
      videoQuality: videoQuality,
      audioQuality: audioQuality,
      audioLanguages: audioLanguages,
      subtitleLanguages: subtitleLanguages,
    );
  }

  /// Selects the primary video stream (preferring `isDefault == true`, else the
  /// first video stream) and extracts resolution, dynamic range, and codec.
  static JellyfinVideoQualityInfo? _parsePrimaryVideoQuality(
    List<JellyfinMediaStreamDto> videoStreams,
  ) {
    if (videoStreams.isEmpty) {
      return null;
    }

    JellyfinMediaStreamDto primaryVideo = videoStreams.first;
    for (final JellyfinMediaStreamDto candidate in videoStreams) {
      if (candidate.isDefault) {
        primaryVideo = candidate;
        break;
      }
    }

    final String? resolutionLabel = _resolveVideoResolution(
      width: primaryVideo.width,
      height: primaryVideo.height,
    );
    final String? dynamicRangeLabel = _resolveDynamicRange(primaryVideo);
    final String? codecLabel = _resolveVideoCodec(primaryVideo.codec);

    final JellyfinVideoQualityInfo qualityInfo = JellyfinVideoQualityInfo(
      resolutionLabel: resolutionLabel,
      dynamicRangeLabel: dynamicRangeLabel,
      codecLabel: codecLabel,
    );
    return qualityInfo.hasAnyBadge ? qualityInfo : null;
  }

  /// Maps pixel dimensions to a compact resolution badge.
  ///
  /// Uses both `width` and `height` thresholds so ultrawide 2.39:1 cinema
  /// encodes (for example `3840x1600` or `1920x800`) are still classified as
  /// `4K` or `1080p` rather than downgraded by their cropped vertical height.
  static String? _resolveVideoResolution({
    required int? width,
    required int? height,
  }) {
    final int safeWidth = width ?? 0;
    final int safeHeight = height ?? 0;
    if (safeWidth <= 0 && safeHeight <= 0) {
      return null;
    }
    if (safeWidth >= 3800 || safeHeight >= 2100) {
      return '4K';
    }
    if (safeWidth >= 1900 || safeHeight >= 1000) {
      return '1080p';
    }
    if (safeWidth >= 1260 || safeHeight >= 700) {
      return '720p';
    }
    if (safeWidth >= 700 || safeHeight >= 480) {
      return '480p';
    }
    return null;
  }

  /// Normalizes HDR metadata using strict precedence:
  /// `DV` > `HDR10+` > `HDR10` > `HDR`.
  ///
  /// WHY: Hybrid Dolby Vision streams frequently report combined Jellyfin
  /// `VideoRangeType` strings such as `DOVIWithHDR10` or `DOVIWithHDR10Plus`
  /// to indicate fallback layers. Checking `DV` first — followed by `HDR10+`,
  /// `HDR10`, and generic `HDR` (`HLG` / `PQ` / `VideoRange == 'HDR'`) —
  /// ensures the highest-fidelity dynamic range badge is surfaced instead of
  /// downgrading Dolby Vision content to base HDR10 or generic HDR.
  static String? _resolveDynamicRange(JellyfinMediaStreamDto videoStream) {
    final String combinedSignals = <String>[
      videoStream.videoRangeType ?? '',
      videoStream.videoRange ?? '',
      videoStream.displayTitle ?? '',
      videoStream.title ?? '',
    ].join(' ').toLowerCase();

    if (combinedSignals.contains('dovi') ||
        combinedSignals.contains('dolby vision') ||
        RegExp(r'\bdv\b').hasMatch(combinedSignals)) {
      return 'DV';
    }
    if (combinedSignals.contains('hdr10+') ||
        combinedSignals.contains('hdr10plus')) {
      return 'HDR10+';
    }
    if (combinedSignals.contains('hdr10')) {
      return 'HDR10';
    }

    final String normalizedRange = (videoStream.videoRange ?? '')
        .trim()
        .toLowerCase();
    final String normalizedRangeType = (videoStream.videoRangeType ?? '')
        .trim()
        .toLowerCase();
    if (normalizedRange == 'hdr' ||
        normalizedRangeType.contains('hdr') ||
        normalizedRangeType.contains('hlg') ||
        normalizedRangeType.contains('pq')) {
      return 'HDR';
    }

    return null;
  }

  static String? _resolveVideoCodec(String? rawCodec) {
    if (rawCodec == null || rawCodec.trim().isEmpty) {
      return null;
    }
    final String normalized = rawCodec.trim().toLowerCase();
    return switch (normalized) {
      'hevc' || 'h265' || 'x265' => 'HEVC',
      'av1' => 'AV1',
      'h264' || 'avc' || 'x264' => 'H.264',
      'vp9' => 'VP9',
      'mpeg4' => 'MPEG-4',
      'vc1' => 'VC-1',
      _ => normalized.toUpperCase(),
    };
  }

  /// Selects the highest-tier primary audio stream and extracts its normalized
  /// format and channel layout badges.
  ///
  /// WHY: Multi-track media files often bundle a flagship object-based or
  /// lossless surround track (`Dolby Atmos`, `TrueHD`, `DTS-HD`) alongside
  /// stereo director commentary or compatibility `AAC 2.0` tracks — and
  /// Jellyfin's `IsDefault` flag may point to a localized compatibility track.
  /// Ranking candidate tracks by immersive/lossless format tier first (breaking
  /// ties by channel count, then `isDefault`) guarantees the Audio Quality pill
  /// reflects the richest audio format present in the media file.
  static JellyfinAudioQualityInfo? _parsePrimaryAudioQuality(
    List<JellyfinMediaStreamDto> audioStreams,
  ) {
    if (audioStreams.isEmpty) {
      return null;
    }

    JellyfinMediaStreamDto bestAudioStream = audioStreams.first;
    ({String? label, int rank}) bestFormat = _resolveAudioFormatWithRank(
      bestAudioStream,
    );

    for (final JellyfinMediaStreamDto candidate in audioStreams.skip(1)) {
      final ({String? label, int rank}) candidateFormat =
          _resolveAudioFormatWithRank(candidate);
      if (_isBetterAudioTrack(
        candidate: candidate,
        candidateRank: candidateFormat.rank,
        currentBest: bestAudioStream,
        currentBestRank: bestFormat.rank,
      )) {
        bestAudioStream = candidate;
        bestFormat = candidateFormat;
      }
    }

    final String? channelLayoutLabel = _resolveChannelLayout(
      channels: bestAudioStream.channels,
      rawLayout: bestAudioStream.channelLayout,
    );

    final JellyfinAudioQualityInfo qualityInfo = JellyfinAudioQualityInfo(
      formatLabel: bestFormat.label,
      channelLayoutLabel: channelLayoutLabel,
    );
    return qualityInfo.hasAnyBadge ? qualityInfo : null;
  }

  static bool _isBetterAudioTrack({
    required JellyfinMediaStreamDto candidate,
    required int candidateRank,
    required JellyfinMediaStreamDto currentBest,
    required int currentBestRank,
  }) {
    if (candidateRank != currentBestRank) {
      return candidateRank > currentBestRank;
    }
    final int candidateChannels = candidate.channels ?? 0;
    final int currentBestChannels = currentBest.channels ?? 0;
    if (candidateChannels != currentBestChannels) {
      return candidateChannels > currentBestChannels;
    }
    return candidate.isDefault && !currentBest.isDefault;
  }

  /// Resolves an audio stream's display format badge paired with its priority
  /// rank (`Dolby Atmos` > `TrueHD` > `DTS-HD` > `DTS` > `EAC3` > `AC3` >
  /// `FLAC` > `AAC` > `Opus`).
  static ({String? label, int rank}) _resolveAudioFormatWithRank(
    JellyfinMediaStreamDto audioStream,
  ) {
    final String normalizedCodec = (audioStream.codec ?? '')
        .trim()
        .toLowerCase();
    final String combinedMetadata = <String>[
      audioStream.profile ?? '',
      audioStream.displayTitle ?? '',
      audioStream.title ?? '',
      normalizedCodec,
    ].join(' ').toLowerCase();

    if (combinedMetadata.contains('atmos')) {
      return (label: 'Dolby Atmos', rank: 90);
    }
    if (normalizedCodec == 'truehd' || combinedMetadata.contains('truehd')) {
      return (label: 'TrueHD', rank: 80);
    }
    if (combinedMetadata.contains('dts-hd') ||
        combinedMetadata.contains('dts:x') ||
        combinedMetadata.contains('dts-x') ||
        combinedMetadata.contains('ma')) {
      if (normalizedCodec == 'dts' || combinedMetadata.contains('dts')) {
        return (label: 'DTS-HD', rank: 75);
      }
    }
    if (normalizedCodec == 'dts' || normalizedCodec == 'dca') {
      return (label: 'DTS', rank: 60);
    }
    if (normalizedCodec == 'eac3' ||
        combinedMetadata.contains('dolby digital+')) {
      return (label: 'EAC3', rank: 55);
    }
    if (normalizedCodec == 'ac3' ||
        combinedMetadata.contains('dolby digital')) {
      return (label: 'AC3', rank: 50);
    }
    if (normalizedCodec == 'flac') {
      return (label: 'FLAC', rank: 45);
    }
    if (normalizedCodec == 'aac') {
      return (label: 'AAC', rank: 40);
    }
    if (normalizedCodec == 'opus') {
      return (label: 'Opus', rank: 35);
    }
    if (normalizedCodec.isNotEmpty) {
      return (label: normalizedCodec.toUpperCase(), rank: 20);
    }
    return (label: null, rank: 0);
  }

  static String? _resolveChannelLayout({
    required int? channels,
    required String? rawLayout,
  }) {
    final String normalizedLayout = (rawLayout ?? '').trim().toLowerCase();
    if (normalizedLayout.contains('7.1') ||
        (channels != null && channels >= 8)) {
      return '7.1';
    }
    if (normalizedLayout.contains('5.1') || channels == 6) {
      return '5.1';
    }
    if (normalizedLayout.contains('2.0') ||
        normalizedLayout.contains('stereo') ||
        channels == 2) {
      return '2.0';
    }
    if (normalizedLayout.contains('1.0') ||
        normalizedLayout.contains('mono') ||
        channels == 1) {
      return '1.0';
    }
    if (normalizedLayout.isNotEmpty) {
      return rawLayout!.trim();
    }
    return null;
  }

  /// Deduplicates language tracks within a single stream category (either all
  /// `Audio` streams or all `Subtitle` streams), keyed by normalized lowercase
  /// ISO language code while preserving first-seen order.
  ///
  /// WHY: A file often includes multiple tracks in the same language (for
  /// example `English 7.1` + `English Commentary`, or `English` + `English SDH`
  /// subtitles). Collapsing duplicates by lowercase language code prevents
  /// repetitive pill clutter while upgrading an entry if a later track with the
  /// same code is flagged `isDefault: true`.
  static List<JellyfinLanguageTrack> _deduplicateLanguageTracks(
    List<JellyfinMediaStreamDto> streams,
  ) {
    final LinkedHashMap<String, JellyfinLanguageTrack> tracksByCode =
        LinkedHashMap<String, JellyfinLanguageTrack>();

    for (final JellyfinMediaStreamDto stream in streams) {
      final String? rawLanguage = stream.language;
      if (rawLanguage == null) {
        continue;
      }
      final String normalizedCode = rawLanguage.trim().toLowerCase();
      if (normalizedCode.isEmpty ||
          _ignoredLanguageCodes.contains(normalizedCode)) {
        continue;
      }

      final JellyfinLanguageTrack? existingTrack = tracksByCode[normalizedCode];
      if (existingTrack == null ||
          (!existingTrack.isDefault && stream.isDefault)) {
        tracksByCode[normalizedCode] = JellyfinLanguageTrack(
          languageCode: normalizedCode,
          displayTitle: stream.displayTitle ?? stream.title,
          isDefault: stream.isDefault,
        );
      }
    }

    return List<JellyfinLanguageTrack>.unmodifiable(tracksByCode.values);
  }
}
