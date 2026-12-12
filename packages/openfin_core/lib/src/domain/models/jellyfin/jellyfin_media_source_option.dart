import 'package:meta/meta.dart';

/// Immutable pre-launch metadata for a single physical Jellyfin `MediaSource`
/// attached to a movie or TV episode.
///
/// Exposed on `JellyfinMediaDetail.mediaSources` and
/// `JellyfinEpisodeItem.mediaSources` so the Media Detail UI can display a
/// pre-launch version picker whenever more than one physical file or cut is
/// available for an item.
@immutable
final class JellyfinMediaSourceOption {
  /// Creates an immutable [JellyfinMediaSourceOption].
  const JellyfinMediaSourceOption({
    required this.id,
    required this.name,
    this.container,
    this.bitrate,
    this.sizeBytes,
    this.runTimeTicks,
    this.videoWidth,
    this.videoHeight,
    this.resolutionLabel,
    this.dynamicRangeLabel,
    this.videoCodecLabel,
  });

  /// Unique Jellyfin media source identifier (`MediaSourceInfo.Id`).
  final String id;

  /// Human-readable source name reported by Jellyfin (for example file name or
  /// cut label).
  final String name;

  /// Optional container format reported by Jellyfin (for example `mkv`, `mp4`).
  final String? container;

  /// Optional total media bitrate in bits per second.
  final int? bitrate;

  /// Optional physical file size in bytes (`MediaSourceInfo.Size`).
  final int? sizeBytes;

  /// Optional total media runtime in Jellyfin ticks (`10,000,000` ticks = 1s).
  final int? runTimeTicks;

  /// Optional primary video stream width in pixels.
  final int? videoWidth;

  /// Optional primary video stream height in pixels.
  final int? videoHeight;

  /// Optional normalized resolution badge label (for example `4K`, `1080p`).
  final String? resolutionLabel;

  /// Optional normalized dynamic range badge label (for example `HDR10`,
  /// `Dolby Vision`, `HLG`).
  final String? dynamicRangeLabel;

  /// Optional normalized primary video codec label (for example `HEVC`,
  /// `H.264`, `AV1`).
  final String? videoCodecLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaSourceOption &&
        other.id == id &&
        other.name == name &&
        other.container == container &&
        other.bitrate == bitrate &&
        other.sizeBytes == sizeBytes &&
        other.runTimeTicks == runTimeTicks &&
        other.videoWidth == videoWidth &&
        other.videoHeight == videoHeight &&
        other.resolutionLabel == resolutionLabel &&
        other.dynamicRangeLabel == dynamicRangeLabel &&
        other.videoCodecLabel == videoCodecLabel;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    container,
    bitrate,
    sizeBytes,
    runTimeTicks,
    videoWidth,
    videoHeight,
    resolutionLabel,
    dynamicRangeLabel,
    videoCodecLabel,
  );

  @override
  String toString() {
    return 'JellyfinMediaSourceOption('
        'id: $id, '
        'name: $name, '
        'container: $container, '
        'bitrate: $bitrate, '
        'sizeBytes: $sizeBytes, '
        'resolutionLabel: $resolutionLabel, '
        'dynamicRangeLabel: $dynamicRangeLabel, '
        'videoCodecLabel: $videoCodecLabel'
        ')';
  }
}
