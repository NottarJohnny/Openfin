import 'package:meta/meta.dart';

/// Raw JSON DTO representing a Jellyfin user payload returned by
/// `GET /Users/Me` or nested inside `POST /Users/AuthenticateByName`.
@immutable
final class JellyfinUserDto {
  /// Creates a [JellyfinUserDto].
  const JellyfinUserDto({
    required this.userId,
    required this.username,
    required this.isAdministrator,
    required this.hasPassword,
  });

  /// Parses and validates a decoded Jellyfin `User` JSON object.
  ///
  /// Throws a [FormatException] when the payload is not a JSON object or lacks
  /// a non-empty `Id`.
  factory JellyfinUserDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin user response was not a JSON object.',
      );
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];
    final Object? rawHasPassword = rawJson['HasPassword'];
    final Object? rawPolicy = rawJson['Policy'];

    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin user payload is missing a non-empty "Id".',
      );
    }

    bool isAdministrator = false;
    if (rawPolicy is Map<Object?, Object?>) {
      final Object? rawIsAdmin = rawPolicy['IsAdministrator'];
      if (rawIsAdmin is bool) {
        isAdministrator = rawIsAdmin;
      }
    }

    return JellyfinUserDto(
      userId: rawId.trim(),
      username: rawName is String ? rawName.trim() : '',
      isAdministrator: isAdministrator,
      hasPassword: rawHasPassword is bool ? rawHasPassword : true,
    );
  }

  /// Jellyfin user identifier (`Id`).
  final String userId;

  /// Display username (`Name`).
  final String username;

  /// Whether `Policy.IsAdministrator` is `true`.
  final bool isAdministrator;

  /// Whether the user account has a password configured (`HasPassword`).
  final bool hasPassword;
}
