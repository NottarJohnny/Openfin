import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_movie_genre.dart';
import '../../../domain/models/jellyfin/jellyfin_movie_item.dart';
import '../../../domain/models/jellyfin/jellyfin_movie_library.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_movie_genres_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_movie_libraries_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_movies_request.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_movies_service.dart';

/// Safe fallback implementation of [JellyfinMoviesService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Every method returns a structured [CollectionResult.failure] carrying
/// [OpenfinErrorCodes.jellyfinConnectorNotConfigured] instead of throwing.
final class UnconfiguredJellyfinMoviesService implements JellyfinMoviesService {
  /// Creates an [UnconfiguredJellyfinMoviesService].
  const UnconfiguredJellyfinMoviesService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinMoviesService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<CollectionResult<JellyfinMovieLibrary>> getMovieLibraries(
    GetJellyfinMovieLibrariesRequest request,
  ) async {
    return CollectionResult<JellyfinMovieLibrary>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinMovieGenre>> getMovieGenres(
    GetJellyfinMovieGenresRequest request,
  ) async {
    return CollectionResult<JellyfinMovieGenre>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinMovieItem>> getMovies(
    GetJellyfinMoviesRequest request,
  ) async {
    return CollectionResult<JellyfinMovieItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
