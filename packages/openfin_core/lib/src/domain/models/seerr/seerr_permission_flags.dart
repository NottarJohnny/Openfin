/// Typed Seerr (Overseerr / Jellyseerr) user permission bitmask constants and
/// pure-Dart capability evaluators.
///
/// Mirrors Seerr's canonical server permission bit flags so UI flows (such as
/// adaptive direct media deletion vs standard removal-request issues, 4K
/// request toggles, and advanced profile selectors) never inspect magic
/// integers directly.
abstract final class SeerrPermissionFlags {
  /// Full server administrator permission (`1 << 1`).
  ///
  /// In Seerr, administrators implicitly hold every other capability.
  static const int admin = 2;

  /// Permission to manage, approve, decline, and delete media requests
  /// (`1 << 4`).
  static const int manageRequests = 16;

  /// Base permission to submit standard media requests (`1 << 5`).
  static const int request = 32;

  /// Permission to submit 4K requests for both movies and TV (`1 << 10`).
  static const int request4k = 1024;

  /// Permission to submit 4K requests for movies (`1 << 11`).
  static const int request4kMovie = 2048;

  /// Permission to submit 4K requests for TV series (`1 << 12`).
  static const int request4kTv = 4096;

  /// Permission to choose custom Radarr/Sonarr servers, quality profiles, and
  /// root folders during request creation (`1 << 13`).
  static const int requestAdvanced = 8192;

  /// Returns `true` when [permissions] includes the [admin] bit.
  static bool isAdmin(int permissions) => (permissions & admin) != 0;

  /// Returns `true` when the user is an administrator or holds
  /// [manageRequests].
  static bool canManageRequests(int permissions) =>
      isAdmin(permissions) || (permissions & manageRequests) != 0;

  /// Returns `true` when the user can directly delete media records (and
  /// optionally Radarr/Sonarr files) in Seerr instead of filing a removal
  /// request issue.
  static bool canDirectRemoveMedia(int permissions) =>
      canManageRequests(permissions);

  /// Returns `true` when the user can submit 4K requests (overall, movie, or
  /// TV).
  static bool canRequest4k(int permissions) =>
      isAdmin(permissions) ||
      (permissions & (request4k | request4kMovie | request4kTv)) != 0;

  /// Returns `true` when the user can submit 4K movie requests.
  static bool canRequest4kMovie(int permissions) =>
      isAdmin(permissions) || (permissions & (request4k | request4kMovie)) != 0;

  /// Returns `true` when the user can submit 4K TV series requests.
  static bool canRequest4kTv(int permissions) =>
      isAdmin(permissions) || (permissions & (request4k | request4kTv)) != 0;

  /// Returns `true` when the user can select custom Radarr/Sonarr servers,
  /// quality profiles, and root folders.
  static bool canRequestAdvanced(int permissions) =>
      isAdmin(permissions) || (permissions & requestAdvanced) != 0;
}
