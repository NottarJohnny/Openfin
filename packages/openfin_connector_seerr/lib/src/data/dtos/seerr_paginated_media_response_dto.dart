import 'package:meta/meta.dart';

import 'seerr_catalogue_item_dto.dart';

/// Raw JSON DTO representing Seerr's paginated catalogue response envelope
/// (`page`, `totalPages`, `totalResults`, and `results`).
@immutable
final class SeerrPaginatedMediaResponseDto {
  /// Creates a [SeerrPaginatedMediaResponseDto].
  const SeerrPaginatedMediaResponseDto({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
  });

  /// Parses a Seerr paginated JSON payload into a
  /// [SeerrPaginatedMediaResponseDto].
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON map or lacks a
  /// valid `results` array.
  factory SeerrPaginatedMediaResponseDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Expected a JSON object for Seerr paginated media response.',
      );
    }

    final Object? rawResults = rawJson['results'];
    if (rawResults is! List<Object?>) {
      throw const FormatException(
        'Seerr paginated media response is missing a results list.',
      );
    }

    final List<SeerrCatalogueItemDto> parsedItems = <SeerrCatalogueItemDto>[];
    for (final Object? entry in rawResults) {
      // Skip malformed individual entries only if non-map; valid maps parse
      // through SeerrCatalogueItemDto.fromJson.
      if (entry is Map<Object?, Object?> && entry['id'] is int) {
        parsedItems.add(SeerrCatalogueItemDto.fromJson(entry));
      }
    }

    final int parsedPage = _readPositiveInt(rawJson['page'], fallback: 1);
    final int parsedTotalPages = _readNonNegativeInt(
      rawJson['totalPages'],
      fallback: parsedPage,
    );
    final int parsedTotalResults = _readNonNegativeInt(
      rawJson['totalResults'],
      fallback: parsedItems.length,
    );

    return SeerrPaginatedMediaResponseDto(
      page: parsedPage,
      totalPages: parsedTotalPages,
      totalResults: parsedTotalResults,
      results: List<SeerrCatalogueItemDto>.unmodifiable(parsedItems),
    );
  }

  /// Current 1-based page index returned by Seerr.
  final int page;

  /// Total number of available pages reported by Seerr.
  final int totalPages;

  /// Total number of matching results across all pages.
  final int totalResults;

  /// Unmodifiable list of raw item DTOs on this page.
  final List<SeerrCatalogueItemDto> results;

  static int _readPositiveInt(Object? value, {required int fallback}) {
    if (value is int && value >= 1) {
      return value;
    }
    return fallback;
  }

  static int _readNonNegativeInt(Object? value, {required int fallback}) {
    if (value is int && value >= 0) {
      return value;
    }
    return fallback;
  }
}
