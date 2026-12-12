import 'package:openfin_core/openfin_core.dart';

/// Deterministic in-memory stub of [JellyfinMediaDetailService] for unit and
/// widget tests inside `feature_library`.
final class StubJellyfinMediaDetailService
    implements JellyfinMediaDetailService {
  /// Creates a [StubJellyfinMediaDetailService] with optional response
  /// overrides.
  StubJellyfinMediaDetailService({
    this.onGetMediaDetail,
    this.onGetSeriesSeasons,
    this.onGetSeasonEpisodes,
    this.onGetNextUpEpisode,
    this.onToggleFavorite,
    this.onTogglePlayed,
    this.onFindItemByExternalIds,
    this.onGetLocalTrailers,
  });

  /// Optional handler overriding [getMediaDetail].
  Future<ObjectResult<JellyfinMediaDetail>> Function(
    GetJellyfinMediaDetailRequest request,
  )?
  onGetMediaDetail;

  /// Optional handler overriding [getSeriesSeasons].
  Future<CollectionResult<JellyfinSeasonItem>> Function(
    GetJellyfinSeriesSeasonsRequest request,
  )?
  onGetSeriesSeasons;

  /// Optional handler overriding [getSeasonEpisodes].
  Future<CollectionResult<JellyfinEpisodeItem>> Function(
    GetJellyfinSeasonEpisodesRequest request,
  )?
  onGetSeasonEpisodes;

  /// Optional handler overriding [getNextUpEpisode].
  Future<ObjectResult<JellyfinEpisodeItem?>> Function(
    GetJellyfinNextUpRequest request,
  )?
  onGetNextUpEpisode;

  /// Optional handler overriding [toggleFavorite].
  Future<ActionResult> Function(ToggleJellyfinFavoriteRequest request)?
  onToggleFavorite;

  /// Optional handler overriding [togglePlayed].
  Future<ActionResult> Function(ToggleJellyfinPlayedRequest request)?
  onTogglePlayed;

  /// Optional handler overriding [findItemByExternalIds].
  Future<ObjectResult<JellyfinCrossLinkMatch?>> Function(
    FindJellyfinItemByExternalIdsRequest request,
  )?
  onFindItemByExternalIds;

  /// Optional handler overriding [getLocalTrailers].
  Future<CollectionResult<MediaTrailerSource>> Function(
    GetJellyfinLocalTrailersRequest request,
  )?
  onGetLocalTrailers;

  /// Recorded local trailer fetch requests.
  final List<GetJellyfinLocalTrailersRequest> localTrailerRequests =
      <GetJellyfinLocalTrailersRequest>[];

  /// Recorded detail fetch requests.
  final List<GetJellyfinMediaDetailRequest> detailRequests =
      <GetJellyfinMediaDetailRequest>[];

  /// Recorded favorite toggle requests.
  final List<ToggleJellyfinFavoriteRequest> favoriteRequests =
      <ToggleJellyfinFavoriteRequest>[];

  /// Recorded played toggle requests.
  final List<ToggleJellyfinPlayedRequest> playedRequests =
      <ToggleJellyfinPlayedRequest>[];

  /// Default movie detail returned when [onGetMediaDetail] is not set.
  static final JellyfinMediaDetail defaultMovieDetail = JellyfinMediaDetail(
    id: 'movie-1',
    title: 'Dune: Part Two',
    isSeries: false,
    overview: 'Paul Atreides unites with Chani and the Fremen.',
    releaseYear: 2024,
    runtimeMinutes: 166,
    communityRating: 8.4,
    officialRating: 'PG-13',
    genres: const <String>['Science Fiction', 'Adventure'],
    mediaStreams: JellyfinMediaStreamSummary(
      videoQuality: const JellyfinVideoQualityInfo(
        resolutionLabel: '4K',
        dynamicRangeLabel: 'DV',
        codecLabel: 'HEVC',
      ),
      audioQuality: const JellyfinAudioQualityInfo(
        formatLabel: 'Dolby Atmos',
        channelLayoutLabel: '7.1',
      ),
      audioLanguages: const <JellyfinLanguageTrack>[
        JellyfinLanguageTrack(languageCode: 'eng', isDefault: true),
      ],
      subtitleLanguages: const <JellyfinLanguageTrack>[
        JellyfinLanguageTrack(languageCode: 'fre', isDefault: true),
      ],
    ),
  );

  /// Default series detail returned when [onGetMediaDetail] is not set and the
  /// requested `itemId` starts with `'series-'`.
  static final JellyfinMediaDetail defaultSeriesDetail = JellyfinMediaDetail(
    id: 'series-1',
    title: 'Severance',
    isSeries: true,
    overview: 'Mark leads a team of office workers whose memories were split.',
    releaseYear: 2022,
    seriesStatus: JellyfinSeriesStatus.continuing,
    communityRating: 8.7,
    officialRating: 'TV-MA',
    seasonCount: 2,
    averageEpisodeRuntimeMinutes: 48,
    genres: const <String>['Drama', 'Thriller'],
  );

  @override
  Future<ObjectResult<JellyfinMediaDetail>> getMediaDetail(
    GetJellyfinMediaDetailRequest request,
  ) async {
    detailRequests.add(request);
    if (onGetMediaDetail != null) {
      return onGetMediaDetail!(request);
    }
    final JellyfinMediaDetail fallback = request.itemId.startsWith('series-')
        ? defaultSeriesDetail
        : defaultMovieDetail;
    return ObjectResult<JellyfinMediaDetail>.success(
      actionType: request.actionType,
      data: fallback,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeasonItem>> getSeriesSeasons(
    GetJellyfinSeriesSeasonsRequest request,
  ) async {
    if (onGetSeriesSeasons != null) {
      return onGetSeriesSeasons!(request);
    }
    return CollectionResult<JellyfinSeasonItem>.success(
      actionType: request.actionType,
      items: const <JellyfinSeasonItem>[
        JellyfinSeasonItem(
          id: 'season-1',
          seasonNumber: 1,
          name: 'Season 1',
          episodeCount: 1,
          unplayedEpisodeCount: 1,
        ),
      ],
      totalCount: 1,
    );
  }

  @override
  Future<CollectionResult<JellyfinEpisodeItem>> getSeasonEpisodes(
    GetJellyfinSeasonEpisodesRequest request,
  ) async {
    if (onGetSeasonEpisodes != null) {
      return onGetSeasonEpisodes!(request);
    }
    return CollectionResult<JellyfinEpisodeItem>.success(
      actionType: request.actionType,
      items: <JellyfinEpisodeItem>[
        JellyfinEpisodeItem(
          id: 'ep-1',
          seriesId: 'series-1',
          seasonId: 'season-1',
          seasonNumber: 1,
          episodeNumber: 1,
          title: 'Good News About Hell',
          overview: 'Mark is promoted to lead a team.',
          runtimeMinutes: 57,
        ),
      ],
      totalCount: 1,
    );
  }

  @override
  Future<ObjectResult<JellyfinEpisodeItem?>> getNextUpEpisode(
    GetJellyfinNextUpRequest request,
  ) async {
    if (onGetNextUpEpisode != null) {
      return onGetNextUpEpisode!(request);
    }
    return ObjectResult<JellyfinEpisodeItem?>.success(
      actionType: request.actionType,
      data: null,
    );
  }

  @override
  Future<ActionResult> toggleFavorite(
    ToggleJellyfinFavoriteRequest request,
  ) async {
    favoriteRequests.add(request);
    if (onToggleFavorite != null) {
      return onToggleFavorite!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ActionResult> togglePlayed(ToggleJellyfinPlayedRequest request) async {
    playedRequests.add(request);
    if (onTogglePlayed != null) {
      return onTogglePlayed!(request);
    }
    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<JellyfinCrossLinkMatch?>> findItemByExternalIds(
    FindJellyfinItemByExternalIdsRequest request,
  ) async {
    if (onFindItemByExternalIds != null) {
      return onFindItemByExternalIds!(request);
    }
    return ObjectResult<JellyfinCrossLinkMatch?>.success(
      actionType: request.actionType,
      data: null,
    );
  }

  @override
  Future<CollectionResult<MediaTrailerSource>> getLocalTrailers(
    GetJellyfinLocalTrailersRequest request,
  ) async {
    localTrailerRequests.add(request);
    if (onGetLocalTrailers != null) {
      return onGetLocalTrailers!(request);
    }
    return CollectionResult<MediaTrailerSource>.success(
      actionType: request.actionType,
      items: const <MediaTrailerSource>[],
      totalCount: 0,
    );
  }
}
