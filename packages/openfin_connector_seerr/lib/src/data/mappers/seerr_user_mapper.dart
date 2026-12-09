import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_user_dto.dart';

/// Maps a [SeerrUserDto] into a pure-Dart [SeerrUserProfile] domain model.
abstract final class SeerrUserMapper {
  /// Converts [dto] into an immutable [SeerrUserProfile].
  ///
  /// Resolves the best display username in priority order (`displayName` →
  /// `username` → `jellyfinUsername` → `email` → [fallbackUsername] →
  /// `dto.id`) so downstream credentials and UI cards always have a non-empty
  /// label.
  static SeerrUserProfile toDomain(
    SeerrUserDto dto, {
    String? fallbackUsername,
  }) {
    final String? trimmedFallback =
        fallbackUsername != null && fallbackUsername.trim().isNotEmpty
        ? fallbackUsername.trim()
        : null;

    final String resolvedUsername =
        dto.displayName ??
        dto.username ??
        dto.jellyfinUsername ??
        dto.email ??
        trimmedFallback ??
        dto.id;

    return SeerrUserProfile(
      userId: dto.id,
      username: resolvedUsername,
      permissions: dto.permissions,
    );
  }
}
