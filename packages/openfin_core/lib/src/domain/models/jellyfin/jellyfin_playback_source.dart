import 'package:meta/meta.dart';

import 'jellyfin_media_stream_track.dart';
import 'jellyfin_playback_method.dart';

/// Immutable negotiated media source returned inside [JellyfinPlaybackInfo].
///
/// Carries resolved Direct Play / Direct Stream / HLS transcoding stream URLs,
/// track inventories, and default track indices, plus source identifiers and
/// bitrate metadata prepared for dynamic quality & multi-version selection
/// (`#35`).
@immutable
final class JellyfinPlaybackSource {
  /// Creates an immutable [JellyfinPlaybackSource].
  JellyfinPlaybackSource({
    required this.mediaSourceId,
    required this.name,
    required this.resolvedPlayMethod,
    required this.resolvedStreamUrl,
    this.directPlayUrl,
    this.transcodingUrl,
    this.container,
    this.bitrate,
    this.sizeBytes,
    this.runTimeTicks,
    this.videoWidth,
    this.videoHeight,
    this.resolutionLabel,
    this.dynamicRangeLabel,
    this.videoCodecLabel,
    this.supportsDirectPlay = false,
    this.supportsDirectStream = false,
    this.supportsTranscoding = false,
    this.defaultAudioStreamIndex,
    this.defaultSubtitleStreamIndex,
    Iterable<JellyfinMediaStreamTrack> audioTracks =
        const <JellyfinMediaStreamTrack>[],
    Iterable<JellyfinMediaStreamTrack> subtitleTracks =
        const <JellyfinMediaStreamTrack>[],
  }) : audioTracks = List<JellyfinMediaStreamTrack>.unmodifiable(audioTracks),
       subtitleTracks = List<JellyfinMediaStreamTrack>.unmodifiable(
         subtitleTracks,
       );

  /// Jellyfin media source identifier (`MediaSourceInfo.Id`).
  final String mediaSourceId;

  /// Human-readable source label (for example filename or version name).
  final String name;

  /// Selected delivery method for [resolvedStreamUrl].
  final JellyfinPlaybackMethod resolvedPlayMethod;

  /// Fully resolved HTTPS URL ready to open in `OpenfinPlayerEngine`.
  final String resolvedStreamUrl;

  /// Optional fully resolved HTTPS Direct Play URL (`Videos/{itemId}/stream`).
  final String? directPlayUrl;

  /// Optional fully resolved HTTPS HLS transcoding URL from Jellyfin.
  final String? transcodingUrl;

  /// Optional source container format (for example `mkv`, `mp4`, `webm`).
  final String? container;

  /// Optional source bitrate in bits per second.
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

  /// Whether the server marked this source as eligible for Direct Play.
  final bool supportsDirectPlay;

  /// Whether the server marked this source as eligible for Direct Stream.
  final bool supportsDirectStream;

  /// Whether the server marked this source as eligible for HLS transcoding.
  final bool supportsTranscoding;

  /// Server-recommended default audio stream index, if any.
  final int? defaultAudioStreamIndex;

  /// Server-recommended default subtitle stream index, if any.
  final int? defaultSubtitleStreamIndex;

  /// Unmodifiable list of available audio tracks for this media source.
  final List<JellyfinMediaStreamTrack> audioTracks;

  /// Unmodifiable list of available embedded and external subtitle tracks.
  final List<JellyfinMediaStreamTrack> subtitleTracks;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! JellyfinPlaybackSource ||
        other.mediaSourceId != mediaSourceId ||
        other.name != name ||
        other.resolvedPlayMethod != resolvedPlayMethod ||
        other.resolvedStreamUrl != resolvedStreamUrl ||
        other.directPlayUrl != directPlayUrl ||
        other.transcodingUrl != transcodingUrl ||
        other.container != container ||
        other.bitrate != bitrate ||
        other.sizeBytes != sizeBytes ||
        other.runTimeTicks != runTimeTicks ||
        other.videoWidth != videoWidth ||
        other.videoHeight != videoHeight ||
        other.resolutionLabel != resolutionLabel ||
        other.dynamicRangeLabel != dynamicRangeLabel ||
        other.videoCodecLabel != videoCodecLabel ||
        other.supportsDirectPlay != supportsDirectPlay ||
        other.supportsDirectStream != supportsDirectStream ||
        other.supportsTranscoding != supportsTranscoding ||
        other.defaultAudioStreamIndex != defaultAudioStreamIndex ||
        other.defaultSubtitleStreamIndex != defaultSubtitleStreamIndex ||
        other.audioTracks.length != audioTracks.length ||
        other.subtitleTracks.length != subtitleTracks.length) {
      return false;
    }
    for (int index = 0; index < audioTracks.length; index++) {
      if (other.audioTracks[index] != audioTracks[index]) {
        return false;
      }
    }
    for (int index = 0; index < subtitleTracks.length; index++) {
      if (other.subtitleTracks[index] != subtitleTracks[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    mediaSourceId,
    name,
    resolvedPlayMethod,
    resolvedStreamUrl,
    directPlayUrl,
    transcodingUrl,
    container,
    bitrate,
    sizeBytes,
    runTimeTicks,
    videoWidth,
    videoHeight,
    resolutionLabel,
    dynamicRangeLabel,
    videoCodecLabel,
    supportsDirectPlay,
    supportsDirectStream,
    supportsTranscoding,
    defaultAudioStreamIndex,
    defaultSubtitleStreamIndex,
    Object.hashAll(audioTracks),
    Object.hashAll(subtitleTracks),
  ]);

  @override
  String toString() {
    return 'JellyfinPlaybackSource('
        'mediaSourceId: $mediaSourceId, '
        'name: $name, '
        'resolvedPlayMethod: $resolvedPlayMethod, '
        'audioTracksCount: ${audioTracks.length}, '
        'subtitleTracksCount: ${subtitleTracks.length}'
        ')';
  }
}
