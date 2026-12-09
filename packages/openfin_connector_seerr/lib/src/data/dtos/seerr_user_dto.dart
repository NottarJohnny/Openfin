import 'package:meta/meta.dart';

/// Raw JSON Data Transfer Object for Seerr user payloads returned by
/// `POST api/v1/auth/jellyfin`, `POST api/v1/auth/local`, and
/// `GET api/v1/auth/me`.
@immutable
final class SeerrUserDto {
  /// Creates a [SeerrUserDto].
  const SeerrUserDto({
    required this.id,
    required this.permissions,
    this.displayName,
    this.username,
    this.jellyfinUsername,
    this.email,
  });

  /// Parses [rawPayload] into a validated [SeerrUserDto].
  ///
  /// Throws a [FormatException] when [rawPayload] is not a JSON object or
  /// lacks a valid `id` (integer or non-empty string).
  factory SeerrUserDto.fromJson(Object? rawPayload) {
    if (rawPayload is! Map<Object?, Object?>) {
      throw const FormatException(
        'Expected a JSON object for Seerr user payload.',
      );
    }

    final Object? rawId = rawPayload['id'];
    final String parsedId;
    if (rawId is int) {
      parsedId = rawId.toString();
    } else if (rawId is String && rawId.trim().isNotEmpty) {
      parsedId = rawId.trim();
    } else {
      throw const FormatException(
        'Seerr user payload is missing a valid "id" field.',
      );
    }

    final Object? rawPermissions = rawPayload['permissions'];
    final int parsedPermissions = rawPermissions is int ? rawPermissions : 0;

    return SeerrUserDto(
      id: parsedId,
      displayName: _readOptionalTrimmedString(rawPayload['displayName']),
      username: _readOptionalTrimmedString(rawPayload['username']),
      jellyfinUsername: _readOptionalTrimmedString(
        rawPayload['jellyfinUsername'],
      ),
      email: _readOptionalTrimmedString(rawPayload['email']),
      permissions: parsedPermissions,
    );
  }

  /// Stringified Seerr user ID.
  final String id;

  /// Optional preferred display name returned by Seerr.
  final String? displayName;

  /// Optional generic username field.
  final String? username;

  /// Optional Jellyfin-linked username field.
  final String? jellyfinUsername;

  /// Optional email address field.
  final String? email;

  /// Seerr permission bitmask.
  final int permissions;

  static String? _readOptionalTrimmedString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
