import 'package:openfin_core/openfin_core.dart';

import 'player_quality_preset.dart';

/// Pure-Dart catalog of Openfin's 14 standard Jellyfin transcoding quality
/// presets and source-aware ladder filtering logic.
abstract final class PlayerQualityPresetCatalog {
  /// Ordered descending list of all 14 supported manual quality presets:
  /// - 4K (2160p): 120, 80, 60, 40 Mbps
  /// - 1080p: 20, 15, 10, 8 Mbps
  /// - 720p: 8, 6, 4 Mbps
  /// - 480p: 3, 1.5 Mbps
  /// - 360p: 720 Kbps
  static const List<PlayerQualityPreset> allPresets = <PlayerQualityPreset>[
    PlayerQualityPreset(
      id: '2160p_120m',
      maxHeight: 2160,
      bitrateBps: 120000000,
      resolutionLabel: '4K',
      bitrateLabel: '120 Mbps',
    ),
    PlayerQualityPreset(
      id: '2160p_80m',
      maxHeight: 2160,
      bitrateBps: 80000000,
      resolutionLabel: '4K',
      bitrateLabel: '80 Mbps',
    ),
    PlayerQualityPreset(
      id: '2160p_60m',
      maxHeight: 2160,
      bitrateBps: 60000000,
      resolutionLabel: '4K',
      bitrateLabel: '60 Mbps',
    ),
    PlayerQualityPreset(
      id: '2160p_40m',
      maxHeight: 2160,
      bitrateBps: 40000000,
      resolutionLabel: '4K',
      bitrateLabel: '40 Mbps',
    ),
    PlayerQualityPreset(
      id: '1080p_20m',
      maxHeight: 1080,
      bitrateBps: 20000000,
      resolutionLabel: '1080p',
      bitrateLabel: '20 Mbps',
    ),
    PlayerQualityPreset(
      id: '1080p_15m',
      maxHeight: 1080,
      bitrateBps: 15000000,
      resolutionLabel: '1080p',
      bitrateLabel: '15 Mbps',
    ),
    PlayerQualityPreset(
      id: '1080p_10m',
      maxHeight: 1080,
      bitrateBps: 10000000,
      resolutionLabel: '1080p',
      bitrateLabel: '10 Mbps',
    ),
    PlayerQualityPreset(
      id: '1080p_8m',
      maxHeight: 1080,
      bitrateBps: 8000000,
      resolutionLabel: '1080p',
      bitrateLabel: '8 Mbps',
    ),
    PlayerQualityPreset(
      id: '720p_8m',
      maxHeight: 720,
      bitrateBps: 8000000,
      resolutionLabel: '720p',
      bitrateLabel: '8 Mbps',
    ),
    PlayerQualityPreset(
      id: '720p_6m',
      maxHeight: 720,
      bitrateBps: 6000000,
      resolutionLabel: '720p',
      bitrateLabel: '6 Mbps',
    ),
    PlayerQualityPreset(
      id: '720p_4m',
      maxHeight: 720,
      bitrateBps: 4000000,
      resolutionLabel: '720p',
      bitrateLabel: '4 Mbps',
    ),
    PlayerQualityPreset(
      id: '480p_3m',
      maxHeight: 480,
      bitrateBps: 3000000,
      resolutionLabel: '480p',
      bitrateLabel: '3 Mbps',
    ),
    PlayerQualityPreset(
      id: '480p_1_5m',
      maxHeight: 480,
      bitrateBps: 1500000,
      resolutionLabel: '480p',
      bitrateLabel: '1.5 Mbps',
    ),
    PlayerQualityPreset(
      id: '360p_720k',
      maxHeight: 360,
      bitrateBps: 720000,
      resolutionLabel: '360p',
      bitrateLabel: '720 Kbps',
    ),
  ];

  /// Returns the subset of [allPresets] eligible for [source] without offering
  /// misleading upscaling presets above the source's native resolution or
  /// bitrate.
  ///
  /// ### WHY Width + Height Thresholds Are Evaluated Together
  /// Ultrawide `2.39:1` cinema encodes frequently carry dimensions such as
  /// `3840×1600` (4K scope) or `1920×800` (1080p scope). Filtering strictly on
  /// `videoHeight` would misclassify a 4K scope file as `1080p` and hide all 4K
  /// presets, or misclassify a 1080p scope file as `720p`. Checking both width
  /// and height thresholds (mirroring `JellyfinMediaStreamParser`) preserves
  /// the true resolution tier for letterboxed/cropped cinema masters.
  ///
  /// When [source] is `null` or exposes neither dimensions nor bitrate
  /// metadata, the full [allPresets] ladder is returned so the user is never
  /// locked out of manual quality controls.
  static List<PlayerQualityPreset> filterForSource(
    JellyfinPlaybackSource? source,
  ) {
    if (source == null) {
      return allPresets;
    }

    final int? effectiveMaxHeight = _resolveNativeTierHeight(
      width: source.videoWidth,
      height: source.videoHeight,
    );
    final int? sourceBitrate = source.bitrate != null && source.bitrate! > 0
        ? source.bitrate
        : null;

    if (effectiveMaxHeight == null && sourceBitrate == null) {
      return allPresets;
    }

    return List<PlayerQualityPreset>.unmodifiable(
      allPresets.where((PlayerQualityPreset preset) {
        if (effectiveMaxHeight != null &&
            preset.maxHeight > effectiveMaxHeight) {
          return false;
        }
        if (sourceBitrate != null && preset.bitrateBps > sourceBitrate) {
          return false;
        }
        return true;
      }),
    );
  }

  /// Returns `true` when [preset] remains valid for [source] according to
  /// [filterForSource].
  static bool isPresetValidForSource(
    PlayerQualityPreset preset,
    JellyfinPlaybackSource? source,
  ) {
    final List<PlayerQualityPreset> eligible = filterForSource(source);
    for (final PlayerQualityPreset candidate in eligible) {
      if (candidate.id == preset.id) {
        return true;
      }
    }
    return false;
  }

  static int? _resolveNativeTierHeight({
    required int? width,
    required int? height,
  }) {
    final int safeWidth = width ?? 0;
    final int safeHeight = height ?? 0;
    if (safeWidth <= 0 && safeHeight <= 0) {
      return null;
    }
    if (safeWidth >= 3800 || safeHeight >= 2100) {
      return 2160;
    }
    if (safeWidth >= 1900 || safeHeight >= 1000) {
      return 1080;
    }
    if (safeWidth >= 1260 || safeHeight >= 700) {
      return 720;
    }
    if (safeWidth >= 700 || safeHeight >= 480) {
      return 480;
    }
    return 360;
  }
}
