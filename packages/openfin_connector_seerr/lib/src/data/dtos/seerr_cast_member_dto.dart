import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single actor entry inside Seerr's
/// `credits.cast[]` payload.
@immutable
final class SeerrCastMemberDto {
  /// Creates a [SeerrCastMemberDto].
  const SeerrCastMemberDto({
    required this.name,
    this.id,
    this.character,
    this.profilePath,
    this.order,
  });

  /// Defensively parses a single Seerr `credits.cast[]` entry, returning
  /// `null` when [rawJson] is not an object or omits a non-empty `name`.
  static SeerrCastMemberDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final String? name = _readOptionalString(rawJson['name']);
    if (name == null) {
      return null;
    }

    return SeerrCastMemberDto(
      id: _readOptionalInt(rawJson['id']),
      name: name,
      character: _readOptionalString(rawJson['character']),
      profilePath: _readOptionalString(rawJson['profilePath']),
      order: _readOptionalInt(rawJson['order']),
    );
  }

  /// Optional numeric TMDB person identifier (`id`).
  final int? id;

  /// Actor display name (`name`).
  final String name;

  /// Optional character name or role (`character`).
  final String? character;

  /// Optional TMDB profile path or Seerr `/imageproxy/...` portrait path
  /// (`profilePath`).
  final String? profilePath;

  /// Optional billing sort order (`order`, lower values appear first).
  final int? order;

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
