import 'package:meta/meta.dart';

/// Raw JSON Data Transfer Object for Seerr's `GET api/v1/settings/public`
/// response.
@immutable
final class SeerrPublicSettingsDto {
  /// Creates a [SeerrPublicSettingsDto].
  const SeerrPublicSettingsDto({
    required this.initialized,
    required this.localLogin,
    this.applicationTitle,
    this.mediaServerType,
  });

  /// Parses [rawPayload] into a validated [SeerrPublicSettingsDto].
  ///
  /// Throws a [FormatException] when [rawPayload] is not a JSON object or
  /// omits a boolean `initialized` field.
  factory SeerrPublicSettingsDto.fromJson(Object? rawPayload) {
    if (rawPayload is! Map<Object?, Object?>) {
      throw const FormatException(
        'Expected a JSON object for Seerr /api/v1/settings/public response.',
      );
    }

    final Object? rawInitialized = rawPayload['initialized'];
    if (rawInitialized is! bool) {
      throw const FormatException(
        'Seerr /api/v1/settings/public response is missing boolean "initialized".',
      );
    }

    // WHY: Older Overseerr versions may omit `localLogin` when local login is
    // enabled by default; treat explicit `false` as disabled and missing as
    // `true`, while rejecting non-boolean malformed values.
    final Object? rawLocalLogin = rawPayload['localLogin'];
    final bool parsedLocalLogin;
    if (rawLocalLogin == null) {
      parsedLocalLogin = true;
    } else if (rawLocalLogin is bool) {
      parsedLocalLogin = rawLocalLogin;
    } else {
      throw const FormatException(
        'Seerr /api/v1/settings/public field "localLogin" must be a boolean.',
      );
    }

    final Object? rawApplicationTitle = rawPayload['applicationTitle'];
    final String? parsedApplicationTitle =
        rawApplicationTitle is String && rawApplicationTitle.trim().isNotEmpty
        ? rawApplicationTitle.trim()
        : null;

    final Object? rawMediaServerType = rawPayload['mediaServerType'];
    final int? parsedMediaServerType = rawMediaServerType is int
        ? rawMediaServerType
        : null;

    return SeerrPublicSettingsDto(
      initialized: rawInitialized,
      localLogin: parsedLocalLogin,
      applicationTitle: parsedApplicationTitle,
      mediaServerType: parsedMediaServerType,
    );
  }

  /// Whether the Seerr server has completed initial setup.
  final bool initialized;

  /// Whether local Seerr account sign-in is enabled.
  final bool localLogin;

  /// Optional instance title configured on the server.
  final String? applicationTitle;

  /// Optional upstream media server type integer (`1` = Plex, `2` = Jellyfin,
  /// `3` = Emby).
  final int? mediaServerType;
}
