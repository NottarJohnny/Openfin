import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_status_dto.dart';

/// Maps a [SeerrStatusDto] into a pure-Dart [SeerrServerStatus] domain model.
abstract final class SeerrStatusMapper {
  /// Converts [dto] into an immutable [SeerrServerStatus].
  static SeerrServerStatus toDomain(SeerrStatusDto dto) {
    return SeerrServerStatus(
      version: dto.version,
      commitTag: dto.commitTag,
      isUpdateAvailable: dto.updateAvailable,
    );
  }
}
