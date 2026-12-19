import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../domain/catalogue_feature_flags_state.dart';
import '../../../domain/catalogue_for_you_rail_id.dart';
import '../../../domain/catalogue_recommendation_seed_source.dart';
import '../catalogue_feature_flags_provider.dart';
import '../catalogue_jellyfin_seed_resolver_provider.dart';
import '../catalogue_seerr_session_provider.dart';
import '../catalogue_seerr_session_state.dart';
import '../seerr_catalogue_service_provider.dart';
import 'catalogue_for_you_rail_state.dart';

/// Family Riverpod provider managing each of the 8 independent `For You`
/// discovery carousel rails with isolated loading, pagination, retry, live
/// feature-flag gating, and live watchlist synchronization.
final catalogueForYouRailProvider =
    NotifierProvider.family<
      CatalogueForYouRailNotifier,
      CatalogueForYouRailState,
      CatalogueForYouRailId
    >(CatalogueForYouRailNotifier.new);

/// Per-rail controller for a single [CatalogueForYouRailId] inside the
/// **Catalogue → For You** discovery hub.
final class CatalogueForYouRailNotifier
    extends Notifier<CatalogueForYouRailState> {
  /// Creates a [CatalogueForYouRailNotifier] bound to [railId].
  CatalogueForYouRailNotifier(this.railId);

  /// Maximum number of Jellyfin or Seerr seeds probed in order before hiding
  /// the contextualized recommendations rail.
  static const int _maxCandidateSeeds = 8;

  /// Target discovery rail managed by this notifier instance.
  final CatalogueForYouRailId railId;

  int _requestGeneration = 0;
  bool _isDisposed = false;
  bool _hasInitializedOnce = false;
  CatalogueSeerrSessionState _session = CatalogueSeerrSessionState.unconfigured;
  bool _isEnabled = false;
  CatalogueJellyfinSeedResolver? _jellyfinSeedResolver;

  @override
  CatalogueForYouRailState build() {
    _isDisposed = false;
    final CatalogueSeerrSessionState session = ref.watch(
      catalogueSeerrSessionProvider,
    );
    // WHY: Selecting strictly this rail's enabled boolean guarantees toggling
    // any sibling For You rail, filters, or trailer flag never rebuilds or
    // cancels this rail's in-flight Seerr requests.
    final bool isRailEnabled = ref.watch(
      catalogueFeatureFlagsProvider.select(
        (CatalogueFeatureFlagsState flags) => flags.isRailEnabled(railId),
      ),
    );
    final CatalogueJellyfinSeedResolver? jellyfinSeedResolver =
        railId == CatalogueForYouRailId.recommendations
        ? ref.watch(catalogueJellyfinSeedResolverProvider)
        : null;
    ref.watch(seerrCatalogueServiceProvider);

    ref.onDispose(() {
      _isDisposed = true;
      _requestGeneration += 1;
    });

    final bool dependenciesChanged =
        !_hasInitializedOnce ||
        _session != session ||
        _isEnabled != isRailEnabled ||
        _jellyfinSeedResolver != jellyfinSeedResolver;

    _session = session;
    _isEnabled = isRailEnabled;
    _jellyfinSeedResolver = jellyfinSeedResolver;

    // Strictly trigger zero network calls when the rail flag is disabled,
    // Seerr is unconfigured, or credentials are still restoring.
    if (!isRailEnabled ||
        session.isRestoring ||
        !session.hasUsableCredentials) {
      _hasInitializedOnce = false;
      _requestGeneration += 1;
      return CatalogueForYouRailState.idle;
    }

    if (dependenciesChanged) {
      _hasInitializedOnce = true;
      scheduleMicrotask(() {
        if (!_isDisposed && _isEnabled && _session.hasUsableCredentials) {
          unawaited(_loadPage(page: 1, isRefresh: false));
        }
      });
      return CatalogueForYouRailState.loading;
    }

    return state;
  }

  /// Pull-to-refresh reload of page 1 for this rail.
  Future<void> refresh() async {
    if (!_isEnabled || !_session.hasUsableCredentials) {
      return;
    }
    await _loadPage(page: 1, isRefresh: true);
  }

  /// Retries loading page 1 after an isolated rail error.
  Future<void> retry() async {
    if (!_isEnabled || !_session.hasUsableCredentials) {
      return;
    }
    await _loadPage(page: 1, isRefresh: false);
  }

  /// Prefetches page `currentPage + 1` when the user scrolls horizontally near
  /// the trailing edge of this rail.
  Future<void> loadNextPage() async {
    if (!_isEnabled ||
        !_session.hasUsableCredentials ||
        state.isLoadingInitial ||
        state.isRefreshing ||
        state.isLoadingMore ||
        !state.hasMore ||
        state.error != null) {
      return;
    }
    await _loadPage(page: state.currentPage + 1, isRefresh: false);
  }

  /// Immediately prepends [item] to the loaded `My Wishlist` rail when the user
  /// adds a title from Media Detail so the rail appears or updates live without
  /// requiring a manual refresh.
  void applyWatchlistItemAdded(SeerrCatalogueItem item) {
    if (railId != CatalogueForYouRailId.watchlist || !_isEnabled) {
      return;
    }
    final List<SeerrCatalogueItem> updatedItems = <SeerrCatalogueItem>[
      item,
      for (final SeerrCatalogueItem existing in state.items)
        if (existing.compositeKey != item.compositeKey) existing,
    ];
    state = state.copyWith(
      items: updatedItems,
      hasLoadedOnce: true,
      isLoadingInitial: false,
      clearError: true,
      isAuthExpired: false,
    );
  }

  /// Immediately removes [tmdbId] + [mediaType] from the loaded `My Wishlist`
  /// rail when the user removes a title from Media Detail (collapsing the rail
  /// cleanly when the final item is removed).
  void applyWatchlistItemRemoved({
    required int tmdbId,
    required SeerrMediaType mediaType,
  }) {
    if (railId != CatalogueForYouRailId.watchlist || !_isEnabled) {
      return;
    }
    final List<SeerrCatalogueItem> remainingItems = <SeerrCatalogueItem>[
      for (final SeerrCatalogueItem existing in state.items)
        if (existing.tmdbId != tmdbId || existing.mediaType != mediaType)
          existing,
    ];
    state = state.copyWith(
      items: remainingItems,
      hasLoadedOnce: true,
      isLoadingInitial: false,
      clearError: true,
      isAuthExpired: false,
    );
  }

  Future<void> _loadPage({required int page, required bool isRefresh}) async {
    final int generation = ++_requestGeneration;
    final bool isInitialPage = page == 1;

    if (isInitialPage) {
      state = state.copyWith(
        isLoadingInitial: !isRefresh,
        isRefreshing: isRefresh,
        isLoadingMore: false,
        clearError: true,
        isAuthExpired: false,
      );
    } else {
      state = state.copyWith(isLoadingMore: true);
    }

    if (railId == CatalogueForYouRailId.recommendations && isInitialPage) {
      await _resolveContextualizedRecommendations(
        generation: generation,
        isRefresh: isRefresh,
      );
      return;
    }

    final CollectionResult<SeerrCatalogueItem>? result = await _fetchRailPage(
      page: page,
    );
    if (_isDisposed || generation != _requestGeneration) {
      return;
    }

    // `null` indicates a graceful empty degradation (for example, user-scoped
    // rails when `session.userId` is unavailable).
    if (result == null) {
      state = state.copyWith(
        items: const <SeerrCatalogueItem>[],
        currentPage: 0,
        hasMore: false,
        isLoadingInitial: false,
        isRefreshing: false,
        isLoadingMore: false,
        hasLoadedOnce: true,
        clearError: true,
        isAuthExpired: false,
      );
      return;
    }

    if (result.isFailure) {
      if (isInitialPage) {
        state = state.copyWith(
          items: isRefresh ? state.items : const <SeerrCatalogueItem>[],
          isLoadingInitial: false,
          isRefreshing: false,
          isLoadingMore: false,
          hasLoadedOnce: true,
          error:
              result.error ??
              const OpenfinError(
                code: OpenfinErrorCodes.seerrUnexpectedResponse,
                localizationKey:
                    OpenfinErrorLocalizationKeys.seerrUnexpectedResponse,
                technicalMessage: 'Failed to load For You discovery rail.',
              ),
          isAuthExpired: result.status == ResultStatus.unauthorized,
        );
      } else {
        state = state.copyWith(isLoadingMore: false);
      }
      return;
    }

    final List<SeerrCatalogueItem> nextItems = isInitialPage
        ? result.items
        : _appendUniqueItems(state.items, result.items);

    state = state.copyWith(
      items: nextItems,
      currentPage: result.page ?? page,
      hasMore: result.hasMore,
      isLoadingInitial: false,
      isRefreshing: false,
      isLoadingMore: false,
      hasLoadedOnce: true,
      clearError: true,
      isAuthExpired: false,
    );
  }

  /// Resolves the single contextualized **Recommended For You** rail using
  /// multi-seed Jellyfin watch-history/favorites resolution with automatic
  /// Seerr user-request fallback.
  ///
  /// // WHY: Personalized recommendations should prefer the user's actual
  /// // Jellyfin watch history/favorites ("Because you watched {title}") while
  /// // remaining 100% functional when Jellyfin is unconfigured, offline, or
  /// // its top watched titles have 0 TMDB recommendations. Iterating candidate
  /// // seeds in recency order and seamlessly falling back to Seerr user
  /// // requests ("Because you requested {title}") guarantees a non-empty rail
  /// // whenever any eligible seed exists, and collapses cleanly to 0dp without
  /// // surfacing a Jellyfin error when neither source yields recommendations.
  Future<void> _resolveContextualizedRecommendations({
    required int generation,
    required bool isRefresh,
  }) async {
    final SeerrCatalogueService seerrService = ref.read(
      seerrCatalogueServiceProvider,
    );
    final Set<String> probedSeedKeys = <String>{};
    bool encounteredAuthExpiry = false;
    OpenfinError? authExpiredError;

    // Stage 1: Optional Jellyfin watch-history & favorites seeds.
    final CatalogueJellyfinSeedResolver? jellyfinResolver =
        _jellyfinSeedResolver;
    if (jellyfinResolver != null) {
      final CollectionResult<JellyfinRecommendationSeed> jellyfinSeedsResult =
          await jellyfinResolver(limit: _maxCandidateSeeds);
      if (_isDisposed || generation != _requestGeneration) {
        return;
      }

      if (jellyfinSeedsResult.isSuccess) {
        for (final JellyfinRecommendationSeed seed
            in jellyfinSeedsResult.items) {
          final String seedKey = '${seed.mediaType.name}:${seed.tmdbId}';
          if (!probedSeedKeys.add(seedKey)) {
            continue;
          }
          final CollectionResult<SeerrCatalogueItem> recommendationsResult =
              await seerrService.getRecommendations(
                GetSeerrRecommendationsRequest(
                  serverUrl: _session.serverUrl!,
                  sessionCredential: _session.sessionCredential!,
                  mediaType: seed.mediaType,
                  tmdbId: seed.tmdbId,
                  languageCode: _session.languageCode,
                ),
              );
          if (_isDisposed || generation != _requestGeneration) {
            return;
          }
          if (recommendationsResult.status == ResultStatus.unauthorized) {
            encounteredAuthExpiry = true;
            authExpiredError = recommendationsResult.error;
            break;
          }
          if (recommendationsResult.isSuccess &&
              recommendationsResult.items.isNotEmpty) {
            state = state.copyWith(
              items: recommendationsResult.items,
              currentPage: recommendationsResult.page ?? 1,
              hasMore: recommendationsResult.hasMore,
              isLoadingInitial: false,
              isRefreshing: false,
              isLoadingMore: false,
              hasLoadedOnce: true,
              clearError: true,
              isAuthExpired: false,
              recommendationSeedTitle: seed.title,
              recommendationSeedSource:
                  CatalogueRecommendationSeedSource.jellyfin,
              recommendationSeedTmdbId: seed.tmdbId,
              recommendationSeedMediaType: seed.mediaType,
            );
            return;
          }
        }
      }
    }

    if (encounteredAuthExpiry) {
      state = state.copyWith(
        items: isRefresh ? state.items : const <SeerrCatalogueItem>[],
        isLoadingInitial: false,
        isRefreshing: false,
        isLoadingMore: false,
        hasLoadedOnce: true,
        error:
            authExpiredError ??
            const OpenfinError(
              code: OpenfinErrorCodes.seerrSessionExpired,
              localizationKey: OpenfinErrorLocalizationKeys.seerrSessionExpired,
              technicalMessage: 'Seerr session expired.',
            ),
        isAuthExpired: true,
      );
      return;
    }

    // Stage 2: Automatic fallback to the signed-in user's recent Seerr requests.
    final int? userId = _session.userId;
    if (userId != null && userId > 0) {
      final CollectionResult<SeerrCatalogueItem> userRequestsResult =
          await seerrService.getUserRequests(
            GetSeerrUserRequestsRequest(
              serverUrl: _session.serverUrl!,
              sessionCredential: _session.sessionCredential!,
              userId: userId,
              languageCode: _session.languageCode,
              pageSize: _maxCandidateSeeds,
            ),
          );
      if (_isDisposed || generation != _requestGeneration) {
        return;
      }

      if (userRequestsResult.status == ResultStatus.unauthorized) {
        state = state.copyWith(
          items: isRefresh ? state.items : const <SeerrCatalogueItem>[],
          isLoadingInitial: false,
          isRefreshing: false,
          isLoadingMore: false,
          hasLoadedOnce: true,
          error:
              userRequestsResult.error ??
              const OpenfinError(
                code: OpenfinErrorCodes.seerrSessionExpired,
                localizationKey:
                    OpenfinErrorLocalizationKeys.seerrSessionExpired,
                technicalMessage: 'Seerr session expired.',
              ),
          isAuthExpired: true,
        );
        return;
      }

      if (userRequestsResult.isSuccess) {
        for (final SeerrCatalogueItem requestedItem
            in userRequestsResult.items) {
          final String seedKey = requestedItem.compositeKey;
          if (!probedSeedKeys.add(seedKey)) {
            continue;
          }
          final CollectionResult<SeerrCatalogueItem> recommendationsResult =
              await seerrService.getRecommendations(
                GetSeerrRecommendationsRequest(
                  serverUrl: _session.serverUrl!,
                  sessionCredential: _session.sessionCredential!,
                  mediaType: requestedItem.mediaType,
                  tmdbId: requestedItem.tmdbId,
                  languageCode: _session.languageCode,
                ),
              );
          if (_isDisposed || generation != _requestGeneration) {
            return;
          }
          if (recommendationsResult.status == ResultStatus.unauthorized) {
            state = state.copyWith(
              items: isRefresh ? state.items : const <SeerrCatalogueItem>[],
              isLoadingInitial: false,
              isRefreshing: false,
              isLoadingMore: false,
              hasLoadedOnce: true,
              error:
                  recommendationsResult.error ??
                  const OpenfinError(
                    code: OpenfinErrorCodes.seerrSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrSessionExpired,
                    technicalMessage: 'Seerr session expired.',
                  ),
              isAuthExpired: true,
            );
            return;
          }
          if (recommendationsResult.isSuccess &&
              recommendationsResult.items.isNotEmpty) {
            state = state.copyWith(
              items: recommendationsResult.items,
              currentPage: recommendationsResult.page ?? 1,
              hasMore: recommendationsResult.hasMore,
              isLoadingInitial: false,
              isRefreshing: false,
              isLoadingMore: false,
              hasLoadedOnce: true,
              clearError: true,
              isAuthExpired: false,
              recommendationSeedTitle: requestedItem.title,
              recommendationSeedSource:
                  CatalogueRecommendationSeedSource.seerrRequest,
              recommendationSeedTmdbId: requestedItem.tmdbId,
              recommendationSeedMediaType: requestedItem.mediaType,
            );
            return;
          }
        }
      }
    }

    // No eligible seed yielded recommendations: hide the rail cleanly.
    state = state.copyWith(
      items: const <SeerrCatalogueItem>[],
      currentPage: 0,
      hasMore: false,
      isLoadingInitial: false,
      isRefreshing: false,
      isLoadingMore: false,
      hasLoadedOnce: true,
      clearError: true,
      isAuthExpired: false,
      clearRecommendationSeed: true,
    );
  }

  Future<CollectionResult<SeerrCatalogueItem>?> _fetchRailPage({
    required int page,
  }) async {
    final SeerrCatalogueService seerrService = ref.read(
      seerrCatalogueServiceProvider,
    );
    final String serverUrl = _session.serverUrl!;
    final String sessionCredential = _session.sessionCredential!;
    final String languageCode = _session.languageCode;

    switch (railId) {
      case CatalogueForYouRailId.trending:
        return seerrService.getTrending(
          GetSeerrTrendingRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.recommendations:
        final int? seedTmdbId = state.recommendationSeedTmdbId;
        final SeerrMediaType? seedMediaType = state.recommendationSeedMediaType;
        if (seedTmdbId == null || seedMediaType == null) {
          return null;
        }
        return seerrService.getRecommendations(
          GetSeerrRecommendationsRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            mediaType: seedMediaType,
            tmdbId: seedTmdbId,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.watchlist:
        final int? userId = _session.userId;
        if (userId == null || userId <= 0) {
          return null;
        }
        return seerrService.getUserWatchlist(
          GetSeerrUserWatchlistRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            userId: userId,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.recentRequests:
        final int? userId = _session.userId;
        if (userId == null || userId <= 0) {
          return null;
        }
        return seerrService.getUserRequests(
          GetSeerrUserRequestsRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            userId: userId,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.popularMovies:
        return seerrService.discoverMedia(
          DiscoverSeerrCatalogueRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            mediaType: SeerrMediaType.movie,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.popularSeries:
        return seerrService.discoverMedia(
          DiscoverSeerrCatalogueRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            mediaType: SeerrMediaType.tv,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.upcomingMovies:
        return seerrService.getUpcomingMedia(
          GetSeerrUpcomingMediaRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            mediaType: SeerrMediaType.movie,
            languageCode: languageCode,
            page: page,
          ),
        );

      case CatalogueForYouRailId.upcomingSeries:
        return seerrService.getUpcomingMedia(
          GetSeerrUpcomingMediaRequest(
            serverUrl: serverUrl,
            sessionCredential: sessionCredential,
            mediaType: SeerrMediaType.tv,
            languageCode: languageCode,
            page: page,
          ),
        );
    }
  }

  List<SeerrCatalogueItem> _appendUniqueItems(
    List<SeerrCatalogueItem> existingItems,
    List<SeerrCatalogueItem> incomingItems,
  ) {
    final Set<String> seenKeys = <String>{
      for (final SeerrCatalogueItem item in existingItems) item.compositeKey,
    };
    final List<SeerrCatalogueItem> merged = List<SeerrCatalogueItem>.of(
      existingItems,
    );
    for (final SeerrCatalogueItem candidate in incomingItems) {
      if (seenKeys.add(candidate.compositeKey)) {
        merged.add(candidate);
      }
    }
    return merged;
  }
}
