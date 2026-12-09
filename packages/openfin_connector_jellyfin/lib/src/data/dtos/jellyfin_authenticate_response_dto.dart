import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

import 'jellyfin_user_dto.dart';

/// Raw JSON DTO representing a Jellyfin `POST /Users/AuthenticateByName`
/// response payload (`AccessToken`, `ServerId`, and nested `User`).
///
/// ### Security Invariant
/// [toString] always replaces [accessToken] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so
/// live bearer tokens are never emitted into logs or crash diagnostics.
@immutable
final class JellyfinAuthenticateResponseDto {
  /// Creates a [JellyfinAuthenticateResponseDto].
  const JellyfinAuthenticateResponseDto({
    required this.accessToken,
    required this.serverId,
    required this.user,
  });

  /// Parses and validates a decoded JSON object from
  /// `POST /Users/AuthenticateByName`.
  ///
  /// Preserves a nullable [accessToken] so the caller can distinguish HTTP 200
  /// responses missing a usable token
  /// ([OpenfinErrorCodes.jellyfinMissingAccessToken]) from general payload
  /// corruption.
  factory JellyfinAuthenticateResponseDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin authentication response was not a JSON object.',
      );
    }

    final Object? rawAccessToken = rawJson['AccessToken'];
    final Object? rawServerId = rawJson['ServerId'];
    final Object? rawUser = rawJson['User'];

    final String? trimmedAccessToken =
        (rawAccessToken is String && rawAccessToken.trim().isNotEmpty)
        ? rawAccessToken.trim()
        : null;
    final String? trimmedServerId =
        (rawServerId is String && rawServerId.trim().isNotEmpty)
        ? rawServerId.trim()
        : null;

    final JellyfinUserDto userDto = JellyfinUserDto.fromJson(rawUser);

    return JellyfinAuthenticateResponseDto(
      accessToken: trimmedAccessToken,
      serverId: trimmedServerId,
      user: userDto,
    );
  }

  /// Server-issued Jellyfin API access token (`AccessToken`), or `null` if
  /// absent/blank.
  final String? accessToken;

  /// Optional server identifier (`ServerId`) returned alongside the session.
  final String? serverId;

  /// Nested authenticated Jellyfin user DTO (`User`).
  final JellyfinUserDto user;

  @override
  String toString() {
    return 'JellyfinAuthenticateResponseDto('
        'accessToken: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'serverId: $serverId, '
        'user: ${user.userId}'
        ')';
  }
}
