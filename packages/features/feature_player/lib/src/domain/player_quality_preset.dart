import 'package:meta/meta.dart';

/// Immutable manual transcoding quality preset selectable inside the player's
/// Quality & Version popover.
///
/// Selecting a [PlayerQualityPreset] sends its [bitrateBps] as
/// `MaxStreamingBitrate` and [maxHeight] as a `CodecProfiles` vertical height
/// ceiling to Jellyfin's `PlaybackInfo` endpoint, forcing server-side HLS
/// transcoding at or below the target tier.
@immutable
final class PlayerQualityPreset {
  /// Creates an immutable [PlayerQualityPreset].
  const PlayerQualityPreset({
    required this.id,
    required this.maxHeight,
    required this.bitrateBps,
    required this.resolutionLabel,
    required this.bitrateLabel,
  });

  /// Stable unique identifier (for example `1080p_10m`, `720p_4m`).
  final String id;

  /// Maximum target vertical video resolution in pixels (`2160`, `1080`,
  /// `720`, `480`, `360`).
  final int maxHeight;

  /// Maximum target streaming bitrate in bits per second.
  final int bitrateBps;

  /// Human-readable resolution label (for example `4K`, `1080p`, `720p`).
  final String resolutionLabel;

  /// Human-readable bitrate label (for example `120 Mbps`, `1.5 Mbps`,
  /// `720 Kbps`).
  final String bitrateLabel;

  /// Formatted display label combining [resolutionLabel] and [bitrateLabel]
  /// (for example `1080p · 10 Mbps`).
  String get displayLabel => '$resolutionLabel · $bitrateLabel';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is PlayerQualityPreset &&
        other.id == id &&
        other.maxHeight == maxHeight &&
        other.bitrateBps == bitrateBps &&
        other.resolutionLabel == resolutionLabel &&
        other.bitrateLabel == bitrateLabel;
  }

  @override
  int get hashCode =>
      Object.hash(id, maxHeight, bitrateBps, resolutionLabel, bitrateLabel);

  @override
  String toString() {
    return 'PlayerQualityPreset('
        'id: $id, '
        'maxHeight: $maxHeight, '
        'bitrateBps: $bitrateBps, '
        'displayLabel: $displayLabel'
        ')';
  }
}
