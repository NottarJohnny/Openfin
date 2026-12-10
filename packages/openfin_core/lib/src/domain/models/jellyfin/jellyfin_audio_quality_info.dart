import 'package:meta/meta.dart';

/// Immutable parsed audio stream quality metadata extracted from a Jellyfin
/// item's highest-priority `Audio` media stream.
@immutable
final class JellyfinAudioQualityInfo {
  /// Creates an immutable [JellyfinAudioQualityInfo].
  const JellyfinAudioQualityInfo({this.formatLabel, this.channelLayoutLabel});

  /// Normalized audio format badge label (for example `Dolby Atmos`, `TrueHD`,
  /// `DTS-HD`, `EAC3`, `AC3`, `AAC`).
  final String? formatLabel;

  /// Normalized channel layout badge label (for example `7.1`, `5.1`, `2.0`).
  final String? channelLayoutLabel;

  /// Returns `true` when at least one audio quality badge is available.
  bool get hasAnyBadge => formatLabel != null || channelLayoutLabel != null;

  /// Returns an ordered unmodifiable list of non-null display labels suitable
  /// for rendering audio quality pills.
  List<String> get displayLabels =>
      List<String>.unmodifiable(<String>[?formatLabel, ?channelLayoutLabel]);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinAudioQualityInfo &&
        other.formatLabel == formatLabel &&
        other.channelLayoutLabel == channelLayoutLabel;
  }

  @override
  int get hashCode => Object.hash(formatLabel, channelLayoutLabel);

  @override
  String toString() {
    return 'JellyfinAudioQualityInfo('
        'formatLabel: $formatLabel, '
        'channelLayoutLabel: $channelLayoutLabel'
        ')';
  }
}
