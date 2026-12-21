import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single crew entry inside Seerr's
/// `credits.crew[]` payload.
@immutable
final class SeerrCrewMemberDto {
  /// Creates a [SeerrCrewMemberDto].
  const SeerrCrewMemberDto({required this.name, this.id, this.job});

  /// Defensively parses a single Seerr `credits.crew[]` entry, returning
  /// `null` when [rawJson] is not an object or omits a non-empty `name`.
  static SeerrCrewMemberDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final String? name = _readOptionalString(rawJson['name']);
    if (name == null) {
      return null;
    }

    return SeerrCrewMemberDto(
      id: _readOptionalInt(rawJson['id']),
      name: name,
      job: _readOptionalString(rawJson['job']),
    );
  }

  /// Optional numeric TMDB person identifier (`id`).
  final int? id;

  /// Crew member display name (`name`).
  final String name;

  /// Optional TMDB crew job title (`job`, e.g. `Director`, `Screenplay`,
  /// `Writer`, `Story`, `Creator`, `Showrunner`).
  final String? job;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }

  static int? _readOptionalInt(Object? rawValue) {
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }
}
