import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory [JellyfinPlaybackService] recording all playback
/// negotiation, progress sync, MediaSegments, and Next Episode calls.
final class FakeJellyfinPlaybackService implements JellyfinPlaybackService {
  /// Creates a [FakeJellyfinPlaybackService].
  FakeJellyfinPlaybackService({
    this.playbackInfoHandler,
    this.segments = const <JellyfinMediaSegment>[],
    this.nextEpisode,
  });

  /// Optional custom handler for [getPlaybackInfo].
  final Future<ObjectResult<JellyfinPlaybackInfo>> Function(
    GetJellyfinPlaybackInfoRequest request,
  )?
  playbackInfoHandler;

  /// Segments returned by [getMediaSegments].
  List<JellyfinMediaSegment> segments;

  /// Next episode returned by [getNextEpisode].
  JellyfinNextEpisodeTarget? nextEpisode;

  /// Recorded [GetJellyfinPlaybackInfoRequest] calls.
  final List<GetJellyfinPlaybackInfoRequest> playbackInfoRequests =
      <GetJellyfinPlaybackInfoRequest>[];

  /// Recorded [ReportJellyfinPlaybackStartRequest] calls.
  final List<ReportJellyfinPlaybackStartRequest> startRequests =
      <ReportJellyfinPlaybackStartRequest>[];

  /// Recorded [ReportJellyfinPlaybackProgressRequest] calls.
  final List<ReportJellyfinPlaybackProgressRequest> progressRequests =
      <ReportJellyfinPlaybackProgressRequest>[];

  /// Recorded [ReportJellyfinPlaybackStoppedRequest] calls.
  final List<ReportJellyfinPlaybackStoppedRequest> stoppedRequests =
      <ReportJellyfinPlaybackStoppedRequest>[];

  /// Recorded [GetJellyfinMediaSegmentsRequest] calls.
  final List<GetJellyfinMediaSegmentsRequest> mediaSegmentsRequests =
      <GetJellyfinMediaSegmentsRequest>[];

  /// Recorded [GetJellyfinNextEpisodeRequest] calls.
  final List<GetJellyfinNextEpisodeRequest> nextEpisodeRequests =
      <GetJellyfinNextEpisodeRequest>[];

  @override
  Future<ObjectResult<JellyfinPlaybackInfo>> getPlaybackInfo(
    GetJellyfinPlaybackInfoRequest request,
  ) async {
    playbackInfoRequests.add(request);
    if (playbackInfoHandler != null) {
      return playbackInfoHandler!(request);
    }
    return ObjectResult<JellyfinPlaybackInfo>.success(
      actionType: request.actionType,
      data: JellyfinPlaybackInfo(
        playSessionId: 'session-${request.itemId}',
        sources: <JellyfinPlaybackSource>[
          JellyfinPlaybackSource(
            mediaSourceId: 'src-${request.itemId}',
            name: 'Default Source',
            resolvedPlayMethod: request.forceTranscoding
                ? JellyfinPlaybackMethod.transcode
                : JellyfinPlaybackMethod.directPlay,
            resolvedStreamUrl: request.forceTranscoding
                ? 'https://media.example.com/videos/${request.itemId}/master.m3u8'
                : 'https://media.example.com/Videos/${request.itemId}/stream?static=true',
            directPlayUrl:
                'https://media.example.com/Videos/${request.itemId}/stream?static=true',
            transcodingUrl:
                'https://media.example.com/videos/${request.itemId}/master.m3u8',
            supportsDirectPlay: !request.forceTranscoding,
            supportsDirectStream: !request.forceTranscoding,
            supportsTranscoding: true,
            defaultAudioStreamIndex: 1,
            audioTracks: const <JellyfinMediaStreamTrack>[
              JellyfinMediaStreamTrack(
                index: 1,
                isAudio: true,
                isSubtitle: false,
                displayTitle: 'English 5.1',
                languageCode: 'eng',
                isDefault: true,
              ),
              JellyfinMediaStreamTrack(
                index: 2,
                isAudio: true,
                isSubtitle: false,
                displayTitle: 'French 5.1',
                languageCode: 'fre',
              ),
            ],
            subtitleTracks: const <JellyfinMediaStreamTrack>[
              JellyfinMediaStreamTrack(
                index: 3,
                isAudio: false,
                isSubtitle: true,
                displayTitle: 'French (SRT)',
                languageCode: 'fre',
                isTextSubtitle: true,
                deliveryMethod: 'Encode',
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Future<ActionResult> reportPlaybackStart(
    ReportJellyfinPlaybackStartRequest request,
  ) async {
    startRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> reportPlaybackProgress(
    ReportJellyfinPlaybackProgressRequest request,
  ) async {
    progressRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> reportPlaybackStopped(
    ReportJellyfinPlaybackStoppedRequest request,
  ) async {
    stoppedRequests.add(request);
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<CollectionResult<JellyfinMediaSegment>> getMediaSegments(
    GetJellyfinMediaSegmentsRequest request,
  ) async {
    mediaSegmentsRequests.add(request);
    return CollectionResult<JellyfinMediaSegment>.success(
      actionType: request.actionType,
      items: segments,
      totalCount: segments.length,
    );
  }

  @override
  Future<ObjectResult<JellyfinNextEpisodeTarget?>> getNextEpisode(
    GetJellyfinNextEpisodeRequest request,
  ) async {
    nextEpisodeRequests.add(request);
    return ObjectResult<JellyfinNextEpisodeTarget?>.success(
      actionType: request.actionType,
      data: nextEpisode,
    );
  }
}
