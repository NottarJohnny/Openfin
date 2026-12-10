import 'package:meta/meta.dart';

/// Raw JSON DTO representing a Seerr media request object returned inside
/// `mediaInfo.requests[]` or as the response body of `POST api/v1/request`.
@immutable
final class SeerrMediaRequestDto {
  /// Creates a [SeerrMediaRequestDto].
  SeerrMediaRequestDto({
    required this.id,
    required this.status,
    this.is4k = false,
    this.requestedByUserId,
    List<int> seasonNumbers = const <int>[],
  }) : seasonNumbers = List<int>.unmodifiable(seasonNumbers);

  /// Parses a Seerr media request JSON object, throwing a [FormatException]
  /// when malformed or missing a numeric `id`.
  factory SeerrMediaRequestDto.fromJson(Object? rawJson) {
    final SeerrMediaRequestDto? parsed = tryFromJson(rawJson);
    if (parsed == null) {
      throw const FormatException(
        'Seerr media request response is malformed or missing numeric id.',
      );
    }
    return parsed;
  }

  /// Attempts to parse a Seerr media request JSON object, returning `null`
  /// when malformed or missing a numeric `id`.
  static SeerrMediaRequestDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['id'];
    if (rawId is! num) {
      return null;
    }

    final Object? rawStatus = rawJson['status'];
    final int status = rawStatus is num ? rawStatus.toInt() : 1;
    final bool is4k = rawJson['is4k'] is bool
        ? rawJson['is4k']! as bool
        : false;

    String? requestedByUserId;
    final Object? rawRequestedBy = rawJson['requestedBy'];
    if (rawRequestedBy is Map<Object?, Object?>) {
      final Object? rawRequesterId = rawRequestedBy['id'];
      if (rawRequesterId is num) {
        requestedByUserId = '${rawRequesterId.toInt()}';
      } else if (rawRequesterId is String && rawRequesterId.trim().isNotEmpty) {
        requestedByUserId = rawRequesterId.trim();
      }
    }

    final List<int> parsedSeasonNumbers = <int>[];
    final Object? rawSeasons = rawJson['seasons'];
    if (rawSeasons is List<Object?>) {
      for (final Object? entry in rawSeasons) {
        if (entry is num) {
          parsedSeasonNumbers.add(entry.toInt());
        } else if (entry is Map<Object?, Object?>) {
          final Object? rawSeasonNumber = entry['seasonNumber'];
          if (rawSeasonNumber is num) {
            parsedSeasonNumbers.add(rawSeasonNumber.toInt());
          }
        }
      }
    }

    return SeerrMediaRequestDto(
      id: rawId.toInt(),
      status: status,
      is4k: is4k,
      requestedByUserId: requestedByUserId,
      seasonNumbers: parsedSeasonNumbers,
    );
  }

  /// Numeric Seerr request identifier (`id`).
  final int id;

  /// Numeric Seerr request status (`1` = pending, `2` = approved,
  /// `3` = declined).
  final int status;

  /// Whether this request targets a 4K profile/server (`is4k`).
  final bool is4k;

  /// Optional stringified Seerr user identifier (`requestedBy.id`).
  final String? requestedByUserId;

  /// Unmodifiable list of requested TV season numbers (`seasons`).
  final List<int> seasonNumbers;
}
