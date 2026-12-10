import 'package:meta/meta.dart';

/// Immutable parsed video stream quality metadata extracted from a Jellyfin
/// item's primary `Video` media stream.
@immutable
final class JellyfinVideoQualityInfo {
  /// Creates an immutable [JellyfinVideoQualityInfo].
  const JellyfinVideoQualityInfo({
    this.resolutionLabel,
    this.dynamicRangeLabel,
    this.codecLabel,
  });

  /// Normalized resolution badge label (for example `4K`, `1080p`, `720p`).
  final String? resolutionLabel;

  /// Normalized HDR / dynamic range badge label (for example `DV`, `HDR10+`,
  /// `HDR10`, `HDR`).
  final String? dynamicRangeLabel;

  /// Normalized video codec badge label (for example `HEVC`, `AV1`, `H.264`).
  final String? codecLabel;

  /// Returns `true` when at least one video quality badge is available.
  bool get hasAnyBadge =>
      resolutionLabel != null ||
      dynamicRangeLabel != null ||
      codecLabel != null;

  /// Returns an ordered unmodifiable list of non-null display labels suitable
  /// for rendering video quality pills.
  List<String> get displayLabels => List<String>.unmodifiable(<String>[
    ?resolutionLabel,
    ?dynamicRangeLabel,
    ?codecLabel,
  ]);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinVideoQualityInfo &&
        other.resolutionLabel == resolutionLabel &&
        other.dynamicRangeLabel == dynamicRangeLabel &&
        other.codecLabel == codecLabel;
  }

  @override
  int get hashCode =>
      Object.hash(resolutionLabel, dynamicRangeLabel, codecLabel);

  @override
  String toString() {
    return 'JellyfinVideoQualityInfo('
        'resolutionLabel: $resolutionLabel, '
        'dynamicRangeLabel: $dynamicRangeLabel, '
        'codecLabel: $codecLabel'
        ')';
  }
}
