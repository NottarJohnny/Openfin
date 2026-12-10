import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/jellyfin/jellyfin_series_genre.dart';
import '../../../domain/models/jellyfin/jellyfin_series_item.dart';
import '../../../domain/models/jellyfin/jellyfin_series_library.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_series_genres_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_series_libraries_request.dart';
import '../../../domain/requests/jellyfin/get_jellyfin_series_request.dart';
import '../../../domain/results/collection_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_series_service.dart';

/// Safe fallback implementation of [JellyfinSeriesService] used when no
/// concrete HTTP connector has been overridden at the composition root.
///
/// Every method returns a structured [CollectionResult.failure] carrying
/// [OpenfinErrorCodes.jellyfinConnectorNotConfigured] instead of throwing.
final class UnconfiguredJellyfinSeriesService implements JellyfinSeriesService {
  /// Creates an [UnconfiguredJellyfinSeriesService].
  const UnconfiguredJellyfinSeriesService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.jellyfinConnectorNotConfigured,
    localizationKey:
        OpenfinErrorLocalizationKeys.jellyfinConnectorNotConfigured,
    technicalMessage:
        'No JellyfinSeriesService implementation is configured in the active '
        'composition root.',
  );

  @override
  Future<CollectionResult<JellyfinSeriesLibrary>> getSeriesLibraries(
    GetJellyfinSeriesLibrariesRequest request,
  ) async {
    return CollectionResult<JellyfinSeriesLibrary>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeriesGenre>> getSeriesGenres(
    GetJellyfinSeriesGenresRequest request,
  ) async {
    return CollectionResult<JellyfinSeriesGenre>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }

  @override
  Future<CollectionResult<JellyfinSeriesItem>> getSeries(
    GetJellyfinSeriesRequest request,
  ) async {
    return CollectionResult<JellyfinSeriesItem>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
