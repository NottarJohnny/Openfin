import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_public_system_info_dto.dart';

/// Maps a validated [JellyfinPublicSystemInfoDto] into `openfin_core`'s
/// immutable [JellyfinPublicSystemInfo] domain model.
abstract final class JellyfinPublicSystemInfoMapper {
  /// Converts [dto] into a [JellyfinPublicSystemInfo].
  static JellyfinPublicSystemInfo toDomain(JellyfinPublicSystemInfoDto dto) {
    return JellyfinPublicSystemInfo(
      serverId: dto.serverId,
      serverName: dto.serverName,
      version: dto.version,
      productName: dto.productName,
      isStartupWizardCompleted: dto.isStartupWizardCompleted,
    );
  }
}
