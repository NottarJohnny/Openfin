import 'package:meta/meta.dart';

import '../credentials/jellyfin_session_credentials.dart';
import 'jellyfin_public_system_info.dart';

/// Immutable outcome of initiating a Jellyfin Quick Connect session via
/// `POST QuickConnect/Initiate`.
///
/// ### Security Invariant
/// - [secret] MUST remain strictly in volatile memory for the duration of the
///   pairing flow and MUST NEVER be persisted to storage.
/// - [toString] always replaces [secret] with
///   [JellyfinSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class JellyfinQuickConnectInitiation {
  /// Creates a [JellyfinQuickConnectInitiation].
  const JellyfinQuickConnectInitiation({
    required this.code,
    required this.secret,
    required this.isAuthenticated,
    required this.serverInfo,
    this.dateAddedUtc,
  });

  /// Short numeric pairing code (typically 6 digits) displayed to the user for
  /// approval inside an already signed-in Jellyfin client.
  final String code;

  /// Ephemeral server-issued Quick Connect secret used to poll status and
  /// exchange for a passwordless `AccessToken` upon approval.
  final String secret;

  /// Whether Jellyfin immediately reported the session as approved.
  final bool isAuthenticated;

  /// Public Jellyfin server metadata verified during pre-flight probing.
  final JellyfinPublicSystemInfo serverInfo;

  /// Optional UTC creation timestamp reported by Jellyfin (`DateAdded`).
  final DateTime? dateAddedUtc;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinQuickConnectInitiation &&
        other.code == code &&
        other.secret == secret &&
        other.isAuthenticated == isAuthenticated &&
        other.serverInfo == serverInfo &&
        other.dateAddedUtc == dateAddedUtc;
  }

  @override
  int get hashCode =>
      Object.hash(code, secret, isAuthenticated, serverInfo, dateAddedUtc);

  @override
  String toString() {
    return 'JellyfinQuickConnectInitiation('
        'code: $code, '
        'secret: ${JellyfinSessionCredentials.redactedSecretPlaceholder}, '
        'isAuthenticated: $isAuthenticated, '
        'serverInfo: $serverInfo, '
        'dateAddedUtc: $dateAddedUtc'
        ')';
  }
}
