import '../../models/trailer/resolved_trailer_stream.dart';
import '../../requests/trailer/resolve_trailer_stream_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart service contract resolving a `MediaTrailerSource` (Jellyfin local
/// trailer or remote YouTube video) into direct playable stream URL(s).
abstract interface class TrailerStreamResolverService {
  /// Resolves [request] into a [ResolvedTrailerStream] ready to be opened by
  /// an `OpenfinPlayerEngine`.
  ///
  /// Returns a structured [ObjectResult.failure] when the target stream is
  /// unavailable, restricted, or fails validation without throwing raw
  /// exceptions across package boundaries.
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  );
}
