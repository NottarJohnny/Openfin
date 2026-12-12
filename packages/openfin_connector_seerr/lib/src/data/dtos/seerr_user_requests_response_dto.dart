import 'package:meta/meta.dart';

import 'seerr_user_request_entry_dto.dart';

/// Raw JSON DTO representing the paginated `pageInfo` + `results[]` envelope
/// returned by Seerr's `GET api/v1/user/{userId}/requests` endpoint.
@immutable
final class SeerrUserRequestsResponseDto {
  /// Creates a [SeerrUserRequestsResponseDto].
  SeerrUserRequestsResponseDto({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.pageSize,
    required Iterable<SeerrUserRequestEntryDto> results,
  }) : results = List<SeerrUserRequestEntryDto>.unmodifiable(results);

  /// Parses a raw Seerr user-requests JSON object, throwing a
  /// [FormatException] when malformed or missing `results`.
  factory SeerrUserRequestsResponseDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Seerr user requests response is not a JSON object.',
      );
    }

    final Object? rawResults = rawJson['results'];
    if (rawResults is! List<Object?>) {
      throw const FormatException(
        'Seerr user requests response is missing a results list.',
      );
    }

    final List<SeerrUserRequestEntryDto> parsedResults =
        <SeerrUserRequestEntryDto>[];
    for (final Object? entry in rawResults) {
      final SeerrUserRequestEntryDto? dto =
          SeerrUserRequestEntryDto.tryFromJson(entry);
      if (dto != null) {
        parsedResults.add(dto);
      }
    }

    final Map<Object?, Object?>? pageInfo =
        rawJson['pageInfo'] is Map<Object?, Object?>
        ? rawJson['pageInfo']! as Map<Object?, Object?>
        : null;

    final int page = _readPositiveInt(pageInfo?['page'], fallback: 1);
    final int totalPages = _readNonNegativeInt(
      pageInfo?['pages'],
      fallback: parsedResults.isEmpty ? 0 : 1,
    );
    final int totalResults = _readNonNegativeInt(
      pageInfo?['results'],
      fallback: parsedResults.length,
    );
    final int pageSize = _readPositiveInt(pageInfo?['pageSize'], fallback: 20);

    return SeerrUserRequestsResponseDto(
      page: page,
      totalPages: totalPages,
      totalResults: totalResults,
      pageSize: pageSize,
      results: parsedResults,
    );
  }

  /// Current 1-based page number from `pageInfo.page`.
  final int page;

  /// Total page count from `pageInfo.pages`.
  final int totalPages;

  /// Total request count from `pageInfo.results`.
  final int totalResults;

  /// Page size echoed by `pageInfo.pageSize`.
  final int pageSize;

  /// Unmodifiable list of parsed request entries for the current page.
  final List<SeerrUserRequestEntryDto> results;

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
