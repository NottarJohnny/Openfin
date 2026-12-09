import 'package:meta/meta.dart';

import '../credentials/jellyfin_session_credentials.dart';
import 'jellyfin_public_system_info.dart';
import 'jellyfin_user_profile.dart';

/// Immutable outcome of a successful Jellyfin sign-in combining the
/// passwordless session credentials ready for encrypted vault persistence with
/// the verified server metadata and authenticated user profile.
@immutable
final class JellyfinAuthenticationResult {
  /// Creates a [JellyfinAuthenticationResult].
  const JellyfinAuthenticationResult({
    required this.credentials,
    required this.serverInfo,
    required this.userProfile,
  });

  /// Passwordless session credentials ready to persist in
  /// `ServerCredentialsVaultService`.
  final JellyfinSessionCredentials credentials;

  /// Public Jellyfin server metadata retrieved during pre-flight probing.
  final JellyfinPublicSystemInfo serverInfo;

  /// Authenticated Jellyfin user profile returned during sign-in.
  final JellyfinUserProfile userProfile;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinAuthenticationResult &&
        other.credentials == credentials &&
        other.serverInfo == serverInfo &&
        other.userProfile == userProfile;
  }

  @override
  int get hashCode => Object.hash(credentials, serverInfo, userProfile);

  @override
  String toString() {
    return 'JellyfinAuthenticationResult('
        'credentials: $credentials, '
        'serverInfo: $serverInfo, '
        'userProfile: $userProfile'
        ')';
  }
}
