import 'package:meta/meta.dart';

/// Immutable audio or subtitle media stream descriptor returned inside a
/// Jellyfin `PlaybackInfo` media source.
@immutable
final class JellyfinMediaStreamTrack {
  /// Creates an immutable [JellyfinMediaStreamTrack].
  const JellyfinMediaStreamTrack({
    required this.index,
    required this.isAudio,
    required this.isSubtitle,
    required this.displayTitle,
    this.languageCode,
    this.codec,
    this.channels,
    this.channelLayout,
    this.isDefault = false,
    this.isForced = false,
    this.isExternal = false,
    this.isTextSubtitle = false,
    this.deliveryMethod,
    this.externalDeliveryUrl,
  });

  /// Zero-based Jellyfin `MediaStream.Index` reported back during track
  /// switching and `Sessions/Playing` progress sync.
  final int index;

  /// Whether this stream represents an audio track.
  final bool isAudio;

  /// Whether this stream represents a subtitle track.
  final bool isSubtitle;

  /// Human-readable display title provided by Jellyfin or synthesized from
  /// language/codec metadata.
  final String displayTitle;

  /// Optional ISO 639 language code (for example `eng`, `fre`, `jpn`).
  final String? languageCode;

  /// Optional codec identifier (for example `aac`, `eac3`, `subrip`, `ass`,
  /// `pgssub`).
  final String? codec;

  /// Optional audio channel count (for example `2`, `6`, `8`).
  final int? channels;

  /// Optional channel layout string (for example `5.1`, `stereo`, `7.1`).
  final String? channelLayout;

  /// Whether Jellyfin marks this track as the default track.
  final bool isDefault;

  /// Whether Jellyfin marks this track as a forced subtitle track.
  final bool isForced;

  /// Whether this subtitle track is stored externally outside the primary
  /// media container.
  final bool isExternal;

  /// Whether this subtitle track is a plain-text format (`SRT`/`subrip`,
  /// `VTT`/`webvtt`) eligible for user subtitle appearance styling overrides.
  ///
  /// Styled formats (`ASS`/`SSA`) and bitmap formats (`PGS`/`VOBSUB`) set this
  /// to `false` so native rendering is preserved.
  final bool isTextSubtitle;

  /// Optional Jellyfin `DeliveryMethod` wire value (`Embed`, `External`,
  /// `Encode`, `Hls`, `Drop`).
  final String? deliveryMethod;

  /// Optional fully resolved HTTPS URL for fetching an external subtitle track.
  final String? externalDeliveryUrl;

  /// Returns `true` when selecting this subtitle track on a transcoded HLS
  /// stream requires server-side `PlaybackInfo` renegotiation (for example
  /// `Encode` burn-in).
  bool get requiresServerRenegotiation =>
      deliveryMethod != null && deliveryMethod!.toLowerCase() == 'encode';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaStreamTrack &&
        other.index == index &&
        other.isAudio == isAudio &&
        other.isSubtitle == isSubtitle &&
        other.displayTitle == displayTitle &&
        other.languageCode == languageCode &&
        other.codec == codec &&
        other.channels == channels &&
        other.channelLayout == channelLayout &&
        other.isDefault == isDefault &&
        other.isForced == isForced &&
        other.isExternal == isExternal &&
        other.isTextSubtitle == isTextSubtitle &&
        other.deliveryMethod == deliveryMethod &&
        other.externalDeliveryUrl == externalDeliveryUrl;
  }

  @override
  int get hashCode => Object.hash(
    index,
    isAudio,
    isSubtitle,
    displayTitle,
    languageCode,
    codec,
    channels,
    channelLayout,
    isDefault,
    isForced,
    isExternal,
    isTextSubtitle,
    deliveryMethod,
    externalDeliveryUrl,
  );

  @override
  String toString() {
    return 'JellyfinMediaStreamTrack('
        'index: $index, '
        'isAudio: $isAudio, '
        'isSubtitle: $isSubtitle, '
        'displayTitle: $displayTitle, '
        'languageCode: $languageCode, '
        'codec: $codec, '
        'isDefault: $isDefault, '
        'isForced: $isForced, '
        'isExternal: $isExternal, '
        'isTextSubtitle: $isTextSubtitle'
        ')';
  }
}
