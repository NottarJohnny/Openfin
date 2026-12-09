import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_public_settings_dto.dart';

/// Maps a [SeerrPublicSettingsDto] into a pure-Dart [SeerrPublicSettings]
/// domain model.
abstract final class SeerrPublicSettingsMapper {
  /// Converts [dto] into an immutable [SeerrPublicSettings].
  static SeerrPublicSettings toDomain(SeerrPublicSettingsDto dto) {
    return SeerrPublicSettings(
      isInitialized: dto.initialized,
      isLocalLoginEnabled: dto.localLogin,
      applicationTitle: dto.applicationTitle,
      mediaServerType: dto.mediaServerType,
    );
  }
}
