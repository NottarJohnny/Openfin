import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_arr_server_dto.dart';

/// Maps raw [SeerrArrServerDto] payloads into immutable [SeerrArrServerConfig]
/// domain entities containing selectable Radarr/Sonarr quality profiles and
/// root folders.
abstract final class SeerrArrServerMapper {
  /// Converts a single [SeerrArrServerDto] into a [SeerrArrServerConfig].
  static SeerrArrServerConfig toDomain(SeerrArrServerDto dto) {
    final List<SeerrQualityProfileOption> profileOptions = dto.profiles
        .map(
          (({int id, String name}) entry) =>
              SeerrQualityProfileOption(id: entry.id, name: entry.name),
        )
        .toList(growable: false);

    final List<SeerrRootFolderOption> rootFolderOptions = dto.rootFolders
        .map(
          (({int id, String path}) entry) =>
              SeerrRootFolderOption(id: entry.id, path: entry.path),
        )
        .toList(growable: false);

    return SeerrArrServerConfig(
      id: dto.id,
      name: dto.name,
      is4k: dto.is4k,
      isDefault: dto.isDefault,
      activeProfileId: dto.activeProfileId,
      activeDirectory: dto.activeDirectory,
      profiles: profileOptions,
      rootFolders: rootFolderOptions,
    );
  }
}
