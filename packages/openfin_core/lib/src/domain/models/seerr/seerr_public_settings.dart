import 'package:meta/meta.dart';

/// Immutable public capability settings returned by Seerr's
/// `GET /api/v1/settings/public` endpoint.
@immutable
final class SeerrPublicSettings {
  /// Creates an immutable [SeerrPublicSettings] snapshot.
  const SeerrPublicSettings({
    required this.isInitialized,
    required this.isLocalLoginEnabled,
    this.applicationTitle,
    this.mediaServerType,
  });

  /// Seerr numeric media server type code representing Jellyfin (`2`).
  ///
  /// Seerr / Jellyseerr / Overseerr public settings encode `mediaServerType`
  /// as `1` (Plex), `2` (Jellyfin), or `3` (Emby).
  static const int jellyfinMediaServerTypeCode = 2;

  /// Whether the Seerr server has completed its initial server-side setup.
  final bool isInitialized;

  /// Whether local Seerr account sign-in (`POST /api/v1/auth/local`) is enabled.
  final bool isLocalLoginEnabled;

  /// Optional custom instance display title configured by the server admin.
  final String? applicationTitle;

  /// Optional upstream media server type integer reported by Seerr (`1` = Plex,
  /// `2` = Jellyfin, `3` = Emby). When `null`, the server did not advertise a
  /// specific media server type.
  final int? mediaServerType;

  /// Returns `true` when [mediaServerType] is explicitly reported as a
  /// non-Jellyfin media server (for example Plex `1` or Emby `3`).
  bool get isExplicitlyNonJellyfinMediaServer =>
      mediaServerType != null && mediaServerType != jellyfinMediaServerTypeCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrPublicSettings &&
        other.isInitialized == isInitialized &&
        other.isLocalLoginEnabled == isLocalLoginEnabled &&
        other.applicationTitle == applicationTitle &&
        other.mediaServerType == mediaServerType;
  }

  @override
  int get hashCode => Object.hash(
    isInitialized,
    isLocalLoginEnabled,
    applicationTitle,
    mediaServerType,
  );

  @override
  String toString() {
    return 'SeerrPublicSettings('
        'isInitialized: $isInitialized, '
        'isLocalLoginEnabled: $isLocalLoginEnabled, '
        'applicationTitle: $applicationTitle, '
        'mediaServerType: $mediaServerType'
        ')';
  }
}
