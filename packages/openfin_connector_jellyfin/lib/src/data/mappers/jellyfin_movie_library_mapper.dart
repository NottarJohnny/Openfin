import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_library_view_dto.dart';

/// Maps raw Jellyfin library view DTOs into [JellyfinMovieLibrary] entities,
/// filtering strictly to libraries whose `CollectionType` is `'movies'`.
abstract final class JellyfinMovieLibraryMapper {
  /// Canonical Jellyfin `CollectionType` value identifying movie libraries.
  static const String moviesCollectionType = 'movies';

  /// Converts a raw `Items` JSON list from `GET Users/{userId}/Views` into an
  /// unmodifiable list of [JellyfinMovieLibrary] instances.
  static List<JellyfinMovieLibrary> toDomainList(List<Object?> rawItems) {
    final List<JellyfinMovieLibrary> libraries = <JellyfinMovieLibrary>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinLibraryViewDto? dto = JellyfinLibraryViewDto.tryFromJson(
        rawEntry,
      );
      if (dto == null || dto.collectionType != moviesCollectionType) {
        continue;
      }
      libraries.add(JellyfinMovieLibrary(id: dto.id, name: dto.name));
    }
    return List<JellyfinMovieLibrary>.unmodifiable(libraries);
  }
}
