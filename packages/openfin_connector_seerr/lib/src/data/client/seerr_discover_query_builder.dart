import 'package:openfin_core/openfin_core.dart';

/// Builds Seerr v1 discovery query parameter maps from
/// [DiscoverSeerrCatalogueRequest], translating movie- vs TV-specific sort and
/// release-date parameter names.
abstract final class SeerrDiscoverQueryBuilder {
  /// Converts [request] into a query parameter map ready for `Dio.get`.
  static Map<String, Object?> buildQueryParameters(
    DiscoverSeerrCatalogueRequest request,
  ) {
    final SeerrCatalogueFilterCriteria filters = request.filters;
    final bool isMovie = request.mediaType == SeerrMediaType.movie;
    final String sortDirection = filters.sortOrder == SortOrder.ascending
        ? 'asc'
        : 'desc';

    final String sortKey = switch (filters.sortField) {
      SeerrCatalogueSortField.popularity => 'popularity.$sortDirection',
      SeerrCatalogueSortField.releaseDate =>
        isMovie
            ? 'primary_release_date.$sortDirection'
            : 'first_air_date.$sortDirection',
      SeerrCatalogueSortField.rating => 'vote_average.$sortDirection',
      SeerrCatalogueSortField.title => 'title.$sortDirection',
    };

    final Map<String, Object?> parameters = <String, Object?>{
      'page': request.page,
      'sortBy': sortKey,
    };

    final String trimmedLanguage = request.languageCode.trim();
    if (trimmedLanguage.isNotEmpty) {
      parameters['language'] = trimmedLanguage;
    }

    if (filters.genreId != null) {
      parameters['genre'] = filters.genreId;
    }

    if (filters.releaseYearFrom != null) {
      final String formattedStartDate = _formatYearStart(
        filters.releaseYearFrom!,
      );
      parameters[isMovie ? 'primaryReleaseDateGte' : 'firstAirDateGte'] =
          formattedStartDate;
    }

    if (filters.releaseYearTo != null) {
      final String formattedEndDate = _formatYearEnd(filters.releaseYearTo!);
      parameters[isMovie ? 'primaryReleaseDateLte' : 'firstAirDateLte'] =
          formattedEndDate;
    }

    if (filters.minVoteAverage != null) {
      parameters['voteAverageGte'] = filters.minVoteAverage;
    }

    if (filters.maxVoteAverage != null) {
      parameters['voteAverageLte'] = filters.maxVoteAverage;
    }

    if (filters.minVoteCount != null) {
      parameters['voteCountGte'] = filters.minVoteCount;
    }

    if (filters.minRuntimeMinutes != null) {
      parameters['withRuntimeGte'] = filters.minRuntimeMinutes;
    }

    if (filters.maxRuntimeMinutes != null) {
      parameters['withRuntimeLte'] = filters.maxRuntimeMinutes;
    }

    final String? trimmedOriginalLanguage = filters.originalLanguage?.trim();
    if (trimmedOriginalLanguage != null && trimmedOriginalLanguage.isNotEmpty) {
      parameters['originalLanguage'] = trimmedOriginalLanguage;
    }

    return parameters;
  }

  static String _formatYearStart(int year) {
    final String paddedYear = year.toString().padLeft(4, '0');
    return '$paddedYear-01-01';
  }

  static String _formatYearEnd(int year) {
    final String paddedYear = year.toString().padLeft(4, '0');
    return '$paddedYear-12-31';
  }
}
