import 'package:openfin_core/openfin_core.dart';

/// Translates typed [GetJellyfinMoviesRequest] and
/// [GetJellyfinMovieGenresRequest] contracts into Jellyfin REST API query
/// parameter maps.
abstract final class JellyfinMovieQueryParametersBuilder {
  /// Comma-separated item metadata fields requested from Jellyfin so poster
  /// cards and the temporary Detail preview have complete data in a single
  /// round-trip.
  static const String movieItemFields = 'Overview,Genres,DateCreated';

  /// Builds query parameters for `GET Users/{userId}/Items` combining
  /// pagination, library scope, search term, sort order, genre, watched
  /// status, and favorites filters natively on the server.
  static Map<String, Object?> buildMoviesQueryParameters(
    GetJellyfinMoviesRequest request,
  ) {
    final JellyfinMovieFilterCriteria filters = request.filters;

    // WHY: Jellyfin paginates with a zero-based `StartIndex` offset rather
    // than 1-based page numbers, while Openfin's `PaginatedRequest` uses
    // 1-based `page` across all connectors.
    final int startIndex = (request.page - 1) * request.pageSize;

    final Map<String, Object?> queryParameters = <String, Object?>{
      'IncludeItemTypes': 'Movie',
      'Recursive': 'true',
      'Fields': movieItemFields,
      'EnableUserData': 'true',
      'ImageTypeLimit': '1',
      'EnableImageTypes': 'Primary',
      'StartIndex': startIndex,
      'Limit': request.pageSize,
      'SortBy': _resolveSortByParameter(filters.sortField),
      'SortOrder': _resolveSortOrderParameter(filters.sortOrder),
    };

    final String? trimmedLibraryId = request.libraryId?.trim();
    if (trimmedLibraryId != null && trimmedLibraryId.isNotEmpty) {
      queryParameters['ParentId'] = trimmedLibraryId;
    }

    final String? trimmedSearchQuery = request.searchQuery?.trim();
    if (trimmedSearchQuery != null && trimmedSearchQuery.isNotEmpty) {
      queryParameters['SearchTerm'] = trimmedSearchQuery;
    }

    final String? trimmedGenreId = filters.genreId?.trim();
    if (trimmedGenreId != null && trimmedGenreId.isNotEmpty) {
      queryParameters['GenreIds'] = trimmedGenreId;
    }

    // WHY: Jellyfin's `Users/{userId}/Items` endpoint accepts ISO-8601 date
    // boundaries (`MinPremiereDate` / `MaxPremiereDate`) rather than bare
    // integer years. Expanding a user-selected year to inclusive calendar
    // boundaries (`YYYY-01-01` through `YYYY-12-31`) matches all movies
    // released anywhere within the requested year span.
    final int? releaseYearFrom = filters.releaseYearFrom;
    if (releaseYearFrom != null) {
      queryParameters['MinPremiereDate'] =
          '${releaseYearFrom.toString().padLeft(4, '0')}-01-01';
    }

    final int? releaseYearTo = filters.releaseYearTo;
    if (releaseYearTo != null) {
      queryParameters['MaxPremiereDate'] =
          '${releaseYearTo.toString().padLeft(4, '0')}-12-31';
    }

    final double? minCommunityRating = filters.minCommunityRating;
    if (minCommunityRating != null) {
      queryParameters['MinCommunityRating'] = minCommunityRating;
    }

    // WHY: Jellyfin combines watched status and favorite constraints inside a
    // single comma-separated `Filters` parameter (for example
    // `IsUnplayed,IsFavorite`) rather than separate boolean query keys.
    final List<String> serverFilters = <String>[];
    switch (filters.watchedFilter) {
      case JellyfinWatchedFilter.all:
        break;
      case JellyfinWatchedFilter.unwatched:
        serverFilters.add('IsUnplayed');
      case JellyfinWatchedFilter.watched:
        serverFilters.add('IsPlayed');
    }
    if (filters.favoritesOnly) {
      serverFilters.add('IsFavorite');
    }
    if (serverFilters.isNotEmpty) {
      queryParameters['Filters'] = serverFilters.join(',');
    }

    return queryParameters;
  }

  /// Builds query parameters for `GET Genres` scoped to movies (and optionally
  /// to a single movie library via `ParentId`).
  static Map<String, Object?> buildGenresQueryParameters({
    required String userId,
    String? libraryId,
  }) {
    final Map<String, Object?> queryParameters = <String, Object?>{
      'UserId': userId,
      'IncludeItemTypes': 'Movie',
      'Recursive': 'true',
      'SortBy': 'SortName',
      'SortOrder': 'Ascending',
    };

    final String? trimmedLibraryId = libraryId?.trim();
    if (trimmedLibraryId != null && trimmedLibraryId.isNotEmpty) {
      queryParameters['ParentId'] = trimmedLibraryId;
    }

    return queryParameters;
  }

  /// Maps [JellyfinMovieSortField] to Jellyfin's `SortBy` wire value, appending
  /// `SortName` as a deterministic secondary tie-breaker for non-title sorts
  /// so cross-page pagination remains stable across identical timestamps or
  /// ratings.
  static String _resolveSortByParameter(JellyfinMovieSortField sortField) {
    return switch (sortField) {
      JellyfinMovieSortField.title => 'SortName',
      JellyfinMovieSortField.dateAdded => 'DateCreated,SortName',
      JellyfinMovieSortField.releaseDate => 'PremiereDate,SortName',
      JellyfinMovieSortField.communityRating => 'CommunityRating,SortName',
    };
  }

  static String _resolveSortOrderParameter(SortOrder sortOrder) {
    return switch (sortOrder) {
      SortOrder.ascending => 'Ascending',
      SortOrder.descending => 'Descending',
    };
  }
}
