import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory stub of [SeerrMediaDetailService] for unit and
/// widget tests inside `feature_catalogue`.
final class StubSeerrMediaDetailService implements SeerrMediaDetailService {
  /// Creates a [StubSeerrMediaDetailService] with optional response overrides.
  StubSeerrMediaDetailService({
    this.onGetMovieDetail,
    this.onGetTvDetail,
    this.onGetTvSeasonEpisodes,
    this.onGetArrServers,
    this.onCreateMediaRequest,
    this.onCancelMediaRequest,
    this.onDeleteMedia,
    this.onCreateIssue,
  });

  /// Optional handler overriding [getMovieDetail].
  Future<ObjectResult<SeerrMediaDetail>> Function(
    GetSeerrMovieDetailRequest request,
  )?
  onGetMovieDetail;

  /// Optional handler overriding [getTvDetail].
  Future<ObjectResult<SeerrMediaDetail>> Function(
    GetSeerrTvDetailRequest request,
  )?
  onGetTvDetail;

  /// Optional handler overriding [getTvSeasonEpisodes].
  Future<CollectionResult<SeerrEpisodeItem>> Function(
    GetSeerrTvSeasonEpisodesRequest request,
  )?
  onGetTvSeasonEpisodes;

  /// Optional handler overriding [getArrServers].
  Future<CollectionResult<SeerrArrServerConfig>> Function(
    GetSeerrArrServersRequest request,
  )?
  onGetArrServers;

  /// Optional handler overriding [createMediaRequest].
  Future<ObjectResult<SeerrMediaRequestSummary>> Function(
    CreateSeerrMediaRequest request,
  )?
  onCreateMediaRequest;

  /// Optional handler overriding [cancelMediaRequest].
  Future<ActionResult> Function(CancelSeerrMediaRequest request)?
  onCancelMediaRequest;

  /// Optional handler overriding [deleteMedia].
  Future<ActionResult> Function(DeleteSeerrMediaRequest request)? onDeleteMedia;

  /// Optional handler overriding [createIssue].
  Future<ActionResult> Function(CreateSeerrIssueRequest request)? onCreateIssue;

  /// Recorded create-request payloads.
  final List<CreateSeerrMediaRequest> createdRequests =
      <CreateSeerrMediaRequest>[];

  /// Recorded delete-media requests.
  final List<DeleteSeerrMediaRequest> deletedMediaRequests =
      <DeleteSeerrMediaRequest>[];

  /// Recorded issue creation requests.
  final List<CreateSeerrIssueRequest> createdIssues =
      <CreateSeerrIssueRequest>[];

  /// Default unrequested movie detail returned when [onGetMovieDetail] is unset.
  static SeerrMediaDetail buildDefaultMovieDetail({
    int tmdbId = 329865,
    String title = 'Arrival',
    String overview = 'A linguist works to communicate with extraterrestrials.',
    int? mediaInfoId,
    SeerrMediaAvailabilityStatus availabilityStatus =
        SeerrMediaAvailabilityStatus.unknown,
  }) {
    return SeerrMediaDetail(
      tmdbId: tmdbId,
      mediaType: SeerrMediaType.movie,
      title: title,
      imdbId: 'tt2543164',
      mediaInfoId: mediaInfoId,
      overview: overview,
      releaseYear: 2016,
      runtimeMinutes: 116,
      voteAverage: 7.9,
      contentRating: 'PG-13',
      genres: const <String>['Science Fiction', 'Drama'],
      spokenLanguages: const <String>['en'],
      availabilityStatus: availabilityStatus,
    );
  }

  @override
  Future<ObjectResult<SeerrMediaDetail>> getMovieDetail(
    GetSeerrMovieDetailRequest request,
  ) async {
    if (onGetMovieDetail != null) {
      return onGetMovieDetail!(request);
    }
    return ObjectResult<SeerrMediaDetail>.success(
      actionType: request.actionType,
      data: buildDefaultMovieDetail(tmdbId: request.tmdbId),
    );
  }

  @override
  Future<ObjectResult<SeerrMediaDetail>> getTvDetail(
    GetSeerrTvDetailRequest request,
  ) async {
    if (onGetTvDetail != null) {
      return onGetTvDetail!(request);
    }
    return ObjectResult<SeerrMediaDetail>.success(
      actionType: request.actionType,
      data: SeerrMediaDetail(
        tmdbId: request.tmdbId,
        mediaType: SeerrMediaType.tv,
        title: 'Andor',
        overview: 'Rebel espionage drama.',
        releaseYear: 2022,
        seasonCount: 1,
        seasons: const <SeerrSeasonSummary>[
          SeerrSeasonSummary(
            seasonNumber: 1,
            name: 'Season 1',
            episodeCount: 1,
          ),
        ],
      ),
    );
  }

  @override
  Future<CollectionResult<SeerrEpisodeItem>> getTvSeasonEpisodes(
    GetSeerrTvSeasonEpisodesRequest request,
  ) async {
    if (onGetTvSeasonEpisodes != null) {
      return onGetTvSeasonEpisodes!(request);
    }
    return CollectionResult<SeerrEpisodeItem>.success(
      actionType: request.actionType,
      items: const <SeerrEpisodeItem>[
        SeerrEpisodeItem(
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Kassa',
          overview: 'Opening episode.',
        ),
      ],
      totalCount: 1,
    );
  }

  @override
  Future<CollectionResult<SeerrArrServerConfig>> getArrServers(
    GetSeerrArrServersRequest request,
  ) async {
    if (onGetArrServers != null) {
      return onGetArrServers!(request);
    }
    return CollectionResult<SeerrArrServerConfig>.success(
      actionType: request.actionType,
      items: const <SeerrArrServerConfig>[],
      totalCount: 0,
    );
  }

  @override
  Future<ObjectResult<SeerrMediaRequestSummary>> createMediaRequest(
    CreateSeerrMediaRequest request,
  ) async {
    createdRequests.add(request);
    if (onCreateMediaRequest != null) {
      return onCreateMediaRequest!(request);
    }
    return ObjectResult<SeerrMediaRequestSummary>.success(
      actionType: request.actionType,
      data: SeerrMediaRequestSummary(
        requestId: 101,
        status: SeerrMediaRequestSummary.statusPending,
        is4k: request.is4k,
      ),
    );
  }

  @override
  Future<ActionResult> cancelMediaRequest(
    CancelSeerrMediaRequest request,
  ) async {
    if (onCancelMediaRequest != null) {
      return onCancelMediaRequest!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> deleteMedia(DeleteSeerrMediaRequest request) async {
    deletedMediaRequests.add(request);
    if (onDeleteMedia != null) {
      return onDeleteMedia!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> createIssue(CreateSeerrIssueRequest request) async {
    createdIssues.add(request);
    if (onCreateIssue != null) {
      return onCreateIssue!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }
}
