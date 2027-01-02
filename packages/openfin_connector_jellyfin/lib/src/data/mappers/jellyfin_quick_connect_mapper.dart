import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_quick_connect_result_dto.dart';

/// Stateless mapper converting [JellyfinQuickConnectResultDto] payloads into
/// immutable `openfin_core` Quick Connect domain models.
abstract final class JellyfinQuickConnectMapper {
  /// Maps an initiation response [dto] and pre-flight [serverInfo] into a
  /// [JellyfinQuickConnectInitiation].
  static JellyfinQuickConnectInitiation toInitiation(
    JellyfinQuickConnectResultDto dto, {
    required JellyfinPublicSystemInfo serverInfo,
  }) {
    return JellyfinQuickConnectInitiation(
      code: dto.code,
      secret: dto.secret,
      isAuthenticated: dto.isAuthenticated,
      serverInfo: serverInfo,
      dateAddedUtc: dto.dateAddedUtc,
    );
  }

  /// Maps a polling response [dto] into a [JellyfinQuickConnectPollState].
  static JellyfinQuickConnectPollState toPollState(
    JellyfinQuickConnectResultDto dto,
  ) {
    return JellyfinQuickConnectPollState(
      code: dto.code,
      secret: dto.secret,
      isAuthenticated: dto.isAuthenticated,
    );
  }
}
