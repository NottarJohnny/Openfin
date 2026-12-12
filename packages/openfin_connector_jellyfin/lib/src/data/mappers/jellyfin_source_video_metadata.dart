import 'package:meta/meta.dart';

/// Immutable value holder for primary video metadata extracted from a Jellyfin
/// `MediaSource`'s `MediaStreams` array.
@immutable
final class JellyfinSourceVideoMetadata {
  /// Creates an immutable [JellyfinSourceVideoMetadata].
  const JellyfinSourceVideoMetadata({
    this.videoWidth,
    this.videoHeight,
    this.resolutionLabel,
    this.dynamicRangeLabel,
    this.videoCodecLabel,
  });

  /// Empty metadata instance used when a media source exposes no video stream.
  static const JellyfinSourceVideoMetadata empty =
      JellyfinSourceVideoMetadata();

  /// Optional primary video stream width in pixels.
  final int? videoWidth;

  /// Optional primary video stream height in pixels.
  final int? videoHeight;

  /// Optional normalized resolution badge label (for example `4K`, `1080p`).
  final String? resolutionLabel;

  /// Optional normalized dynamic range badge label (for example `DV`,
  /// `HDR10+`, `HDR10`, `HDR`).
  final String? dynamicRangeLabel;

  /// Optional normalized video codec label (for example `HEVC`, `H.264`, `AV1`).
  final String? videoCodecLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSourceVideoMetadata &&
        other.videoWidth == videoWidth &&
        other.videoHeight == videoHeight &&
        other.resolutionLabel == resolutionLabel &&
        other.dynamicRangeLabel == dynamicRangeLabel &&
        other.videoCodecLabel == videoCodecLabel;
  }

  @override
  int get hashCode => Object.hash(
    videoWidth,
    videoHeight,
    resolutionLabel,
    dynamicRangeLabel,
    videoCodecLabel,
  );
}
