import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_series_item_dto.dart';
import '../dtos/jellyfin_series_user_data_dto.dart';
import 'jellyfin_image_url_builder.dart';

/// Maps raw [JellyfinSeriesItemDto] payloads into pure-Dart
/// [JellyfinSeriesItem] domain entities, including ISO-8601 `EndDate` year
/// extraction, case-insensitive `Status` normalization, and unplayed episode
/// count suppression when a series is marked fully played.
abstract final class JellyfinSeriesItemMapper {
  /// Converts a raw `Items` JSON list from `GET Users/{userId}/Items` into an
  /// unmodifiable list of [JellyfinSeriesItem] entities.
  static List<JellyfinSeriesItem> toDomainList({
    required List<Object?> rawItems,
    required String canonicalServerUrl,
  }) {
    final List<JellyfinSeriesItem> seriesList = <JellyfinSeriesItem>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinSeriesItemDto? dto = JellyfinSeriesItemDto.tryFromJson(
        rawEntry,
      );
      if (dto == null) {
        continue;
      }
      seriesList.add(
        toDomain(dto: dto, canonicalServerUrl: canonicalServerUrl),
      );
    }
    return List<JellyfinSeriesItem>.unmodifiable(seriesList);
  }

  /// Converts a single [JellyfinSeriesItemDto] into a [JellyfinSeriesItem].
  static JellyfinSeriesItem toDomain({
    required JellyfinSeriesItemDto dto,
    required String canonicalServerUrl,
  }) {
    final int? endYear = _extractYearFromIsoDate(dto.endDate);
    final JellyfinSeriesStatus status = _normalizeSeriesStatus(dto.status);
    final int unplayedEpisodeCount = _resolveUnplayedEpisodeCount(dto.userData);
    final String? posterUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: dto.id,
      primaryImageTag: dto.primaryImageTag,
    );

    return JellyfinSeriesItem(
      id: dto.id,
      title: dto.name,
      premiereYear: dto.productionYear,
      endYear: endYear,
      status: status,
      communityRating: dto.communityRating,
      overview: dto.overview,
      genres: dto.genres,
      posterUrl: posterUrl,
      isPlayed: dto.userData.isPlayed,
      unplayedEpisodeCount: unplayedEpisodeCount,
      isFavorite: dto.userData.isFavorite,
    );
  }

  /// Extracts a four-digit calendar year from a Jellyfin ISO-8601 `EndDate`
  /// string (for example `'2022-05-19T00:00:00.0000000Z'`).
  ///
  /// Returns `null` when [rawEndDate] is absent or malformed so UI formatters
  /// degrade gracefully to premiere year or ongoing range formatting.
  static int? _extractYearFromIsoDate(String? rawEndDate) {
    if (rawEndDate == null || rawEndDate.trim().isEmpty) {
      return null;
    }
    final DateTime? parsedDate = DateTime.tryParse(rawEndDate.trim());
    if (parsedDate == null || parsedDate.year <= 0) {
      return null;
    }
    return parsedDate.year;
  }

  /// Normalizes Jellyfin's raw `Status` string into a typed
  /// [JellyfinSeriesStatus] enum without assuming exact casing from older or
  /// third-party metadata providers.
  static JellyfinSeriesStatus _normalizeSeriesStatus(String? rawStatus) {
    if (rawStatus == null) {
      return JellyfinSeriesStatus.unknown;
    }
    return switch (rawStatus.trim().toLowerCase()) {
      'continuing' => JellyfinSeriesStatus.continuing,
      'ended' => JellyfinSeriesStatus.ended,
      _ => JellyfinSeriesStatus.unknown,
    };
  }

  /// Resolves the positive unplayed episode count to expose on the domain
  /// entity.
  ///
  /// ### Invariant
  /// When `userData.isPlayed == true`, always returns `0` even if a server
  /// payload includes a stale non-zero `UnplayedItemCount`, ensuring poster
  /// cards and detail previews render `Watched` exclusively and never a
  /// contradictory unplayed episode badge.
  static int _resolveUnplayedEpisodeCount(JellyfinSeriesUserDataDto userData) {
    if (userData.isPlayed) {
      return 0;
    }
    final int? rawCount = userData.unplayedItemCount;
    if (rawCount == null || rawCount <= 0) {
      return 0;
    }
    return rawCount;
  }
}
