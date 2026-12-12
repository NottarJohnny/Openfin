import 'package:meta/meta.dart';

import '../../models/trailer/media_trailer_source.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used by `TrailerStreamResolverService` to resolve a
/// [MediaTrailerSource] into direct playable video/audio stream URLs.
@immutable
final class ResolveTrailerStreamRequest extends BaseRequest {
  /// Creates a [ResolveTrailerStreamRequest].
  const ResolveTrailerStreamRequest({
    required this.trailer,
    this.preferAudioStream = true,
    this.maxVideoHeight = 1080,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Target trailer candidate to resolve.
  final MediaTrailerSource trailer;

  /// Whether an adaptive external audio stream should be resolved alongside a
  /// video-only stream when a high-resolution muxed stream is unavailable.
  final bool preferAudioStream;

  /// Maximum preferred video vertical resolution in pixels (typically `720`
  /// for ambient detail headers and `1080` for fullscreen playback).
  final int maxVideoHeight;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResolveTrailerStreamRequest &&
        other.trailer == trailer &&
        other.preferAudioStream == preferAudioStream &&
        other.maxVideoHeight == maxVideoHeight &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    trailer,
    preferAudioStream,
    maxVideoHeight,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ResolveTrailerStreamRequest('
        'trailerId: ${trailer.id}, '
        'origin: ${trailer.origin}, '
        'preferAudioStream: $preferAudioStream, '
        'maxVideoHeight: $maxVideoHeight'
        ')';
  }
}
