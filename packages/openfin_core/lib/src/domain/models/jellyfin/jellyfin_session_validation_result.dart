import 'package:meta/meta.dart';

import 'jellyfin_public_system_info.dart';
import 'jellyfin_user_profile.dart';

/// Immutable outcome of validating an existing persisted Jellyfin session via
/// `GET /Users/Me` and `GET /System/Info/Public`.
@immutable
final class JellyfinSessionValidationResult {
  /// Creates a [JellyfinSessionValidationResult].
  const JellyfinSessionValidationResult({
    required this.serverInfo,
    required this.userProfile,
  });

  /// Refreshed public server metadata from the active Jellyfin server.
  final JellyfinPublicSystemInfo serverInfo;

  /// Verified authenticated Jellyfin user profile.
  final JellyfinUserProfile userProfile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinSessionValidationResult &&
        other.serverInfo == serverInfo &&
        other.userProfile == userProfile;
  }

  @override
  int get hashCode => Object.hash(serverInfo, userProfile);

  @override
  String toString() {
    return 'JellyfinSessionValidationResult('
        'serverInfo: $serverInfo, '
        'userProfile: $userProfile'
        ')';
  }
}
