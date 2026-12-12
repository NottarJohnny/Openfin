import 'package:meta/meta.dart';

import 'seerr_watchlist_item_dto.dart';

/// Raw JSON DTO representing the paginated envelope returned by Seerr's
/// `GET api/v1/user/{userId}/watchlist` endpoint.
@immutable
final class SeerrWatchlistResponseDto {
  /// Creates a [SeerrWatchlistResponseDto].
  SeerrWatchlistResponseDto({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required Iterable<SeerrWatchlistItemDto> results,
  }) : results = List<SeerrWatchlistItemDto>.unmodifiable(results);

  /// Parses a raw Seerr watchlist response JSON map, throwing a
  /// [FormatException] when the top-level payload is not a JSON object or
  /// `results` is not a list.
  factory SeerrWatchlistResponseDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Seerr user watchlist response is not a JSON object.',
      );
    }

    final Object? rawResults = rawJson['results'];
    if (rawResults is! List<Object?>) {
      throw const FormatException(
        'Seerr user watchlist response is missing a results list.',
      );
    }

    final List<SeerrWatchlistItemDto> parsedResults = <SeerrWatchlistItemDto>[];
    for (final Object? entry in rawResults) {
      final SeerrWatchlistItemDto? dto = SeerrWatchlistItemDto.tryFromJson(
        entry,
      );
      if (dto != null) {
        parsedResults.add(dto);
      }
    }

    final int page = _readPositiveInt(rawJson['page'], fallback: 1);
    final int totalPages = _readNonNegativeInt(
      rawJson['totalPages'],
      fallback: parsedResults.isEmpty ? 0 : 1,
    );
    final int totalResults = _readNonNegativeInt(
      rawJson['totalResults'],
      fallback: parsedResults.length,
    );

    return SeerrWatchlistResponseDto(
      page: page,
      totalPages: totalPages,
      totalResults: totalResults,
      results: parsedResults,
    );
  }

  /// Current 1-based page number.
  final int page;

  /// Total number of available watchlist pages.
  final int totalPages;

  /// Total number of watchlist items across all pages.
  final int totalResults;

  /// Unmodifiable list of parsed watchlist rows for the current page.
  final List<SeerrWatchlistItemDto> results;

  static int _readPositiveInt(Object? rawValue, {required int fallback}) {
    if (rawValue is num && rawValue.toInt() > 0) {
      return rawValue.toInt();
    }
    return fallback;
  }

  static int _readNonNegativeInt(Object? rawValue, {required int fallback}) {
    if (rawValue is num && rawValue.toInt() >= 0) {
      return rawValue.toInt();
    }
    return fallback;
  }
}
