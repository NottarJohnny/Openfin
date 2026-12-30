import 'package:meta/meta.dart';

import '../credentials/jellyfin_session_credentials.dart';

/// Immutable approval status snapshot returned by polling Jellyfin via
/// `GET QuickConnect/Connect?secret=<secret>`.
///
/// ### Security Invariant
/// [toString] always replaces [secret] with
/// [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class JellyfinQuickConnectPollState {
  /// Creates a [JellyfinQuickConnectPollState].
  const JellyfinQuickConnectPollState({
    required this.code,
    required this.secret,
    required this.isAuthenticated,
  });

  /// Pairing code associated with this Quick Connect session.
  final String code;

  /// Ephemeral server-issued Quick Connect secret echoed by Jellyfin.
  final String secret;

  /// Whether the user has approved this Quick Connect code in Jellyfin and
  /// [secret] is now ready to be exchanged via `Users/AuthenticateWithQuickConnect`.
  final bool isAuthenticated;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinQuickConnectPollState &&
        other.code == code &&
        other.secret == secret &&
        other.isAuthenticated == isAuthenticated;
  }

  @override
  int get hashCode => Object.hash(code, secret, isAuthenticated);

  @override
  String toString() {
    return 'JellyfinQuickConnectPollState('
        'code: $code, '
        'secret: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'isAuthenticated: $isAuthenticated'
        ')';
  }
}
