import 'package:meta/meta.dart';

/// Immutable identity and permissions profile for an authenticated Seerr user.
@immutable
final class SeerrUserProfile {
  /// Creates an immutable [SeerrUserProfile].
  const SeerrUserProfile({
    required this.userId,
    required this.username,
    required this.permissions,
  });

  /// Canonical stringified Seerr user identifier.
  final String userId;

  /// Best available display username or account label for the Seerr user.
  final String username;

  /// Seerr permission bitmask reported for the user.
  final int permissions;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrUserProfile &&
        other.userId == userId &&
        other.username == username &&
        other.permissions == permissions;
  }

  @override
  int get hashCode => Object.hash(userId, username, permissions);

  @override
  String toString() {
    return 'SeerrUserProfile('
        'userId: $userId, '
        'username: $username, '
        'permissions: $permissions'
        ')';
  }
}
