import 'package:meta/meta.dart';

/// Immutable authenticated Jellyfin user profile returned by
/// `POST /Users/AuthenticateByName` or `GET /Users/Me`.
@immutable
final class JellyfinUserProfile {
  /// Creates a [JellyfinUserProfile].
  const JellyfinUserProfile({
    required this.userId,
    required this.username,
    required this.isAdministrator,
    required this.hasPassword,
  });

  /// Unique Jellyfin user identifier (`Id`).
  final String userId;

  /// Display username of the authenticated Jellyfin account (`Name`).
  final String username;

  /// Whether the user has Jellyfin server administrator privileges
  /// (`Policy.IsAdministrator`).
  final bool isAdministrator;

  /// Whether the Jellyfin user account has a configured password
  /// (`HasPassword`).
  final bool hasPassword;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinUserProfile &&
        other.userId == userId &&
        other.username == username &&
        other.isAdministrator == isAdministrator &&
        other.hasPassword == hasPassword;
  }

  @override
  int get hashCode =>
      Object.hash(userId, username, isAdministrator, hasPassword);

  @override
  String toString() {
    return 'JellyfinUserProfile('
        'userId: $userId, '
        'username: $username, '
        'isAdministrator: $isAdministrator, '
        'hasPassword: $hasPassword'
        ')';
  }
}
