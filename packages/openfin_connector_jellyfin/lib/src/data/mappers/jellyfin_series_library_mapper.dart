import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_library_view_dto.dart';

/// Maps raw Jellyfin library view DTOs into [JellyfinSeriesLibrary] entities,
/// filtering strictly to libraries whose `CollectionType` is `'tvshows'`.
abstract final class JellyfinSeriesLibraryMapper {
  /// Canonical Jellyfin `CollectionType` value identifying TV series libraries.
  static const String tvShowsCollectionType = 'tvshows';

  /// Converts a raw `Items` JSON list from `GET Users/{userId}/Views` into an
  /// unmodifiable list of [JellyfinSeriesLibrary] instances.
  static List<JellyfinSeriesLibrary> toDomainList(List<Object?> rawItems) {
    final List<JellyfinSeriesLibrary> libraries = <JellyfinSeriesLibrary>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinLibraryViewDto? dto = JellyfinLibraryViewDto.tryFromJson(
        rawEntry,
      );
      if (dto == null || dto.collectionType != tvShowsCollectionType) {
        continue;
      }
      libraries.add(JellyfinSeriesLibrary(id: dto.id, name: dto.name));
    }
    return List<JellyfinSeriesLibrary>.unmodifiable(libraries);
  }
}
