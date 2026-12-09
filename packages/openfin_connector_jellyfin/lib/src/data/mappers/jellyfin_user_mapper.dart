import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_user_dto.dart';

/// Maps a validated [JellyfinUserDto] into `openfin_core`'s immutable
/// [JellyfinUserProfile] domain model.
abstract final class JellyfinUserMapper {
  /// Converts [dto] into a [JellyfinUserProfile].
  ///
  /// When the server omits or blanks `Name`, [fallbackUsername] (if non-empty)
  /// is used so the UI always displays a meaningful user identifier.
  static JellyfinUserProfile toDomain(
    JellyfinUserDto dto, {
    String? fallbackUsername,
  }) {
    final String resolvedUsername = dto.username.isNotEmpty
        ? dto.username
        : (fallbackUsername?.trim().isNotEmpty == true
              ? fallbackUsername!.trim()
              : dto.userId);

    return JellyfinUserProfile(
      userId: dto.userId,
      username: resolvedUsername,
      isAdministrator: dto.isAdministrator,
      hasPassword: dto.hasPassword,
    );
  }
}
