import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_auth_mode.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to authenticate a user against a Seerr server using
/// either a linked Jellyfin account or a local Seerr account.
///
/// ### Security Invariant
/// [toString] always replaces [password] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`) so raw
/// passwords are never emitted into logs or crash diagnostics.
@immutable
final class AuthenticateSeerrRequest extends BaseRequest {
  /// Creates an [AuthenticateSeerrRequest].
  const AuthenticateSeerrRequest({
    required this.rawServerUrl,
    required this.authMode,
    required this.accountIdentifier,
    required this.password,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.authenticate);

  /// User-entered or canonical Seerr server base URL.
  final String rawServerUrl;

  /// Selected Seerr authentication mode (`jellyfin` or `local`).
  final SeerrAuthMode authMode;

  /// Username (for Jellyfin login) or email address (for local Seerr login).
  final String accountIdentifier;

  /// Transient plaintext password submitted only for the sign-in request and
  /// never persisted to disk.
  final String password;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AuthenticateSeerrRequest &&
        other.rawServerUrl == rawServerUrl &&
        other.authMode == authMode &&
        other.accountIdentifier == accountIdentifier &&
        other.password == password &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    rawServerUrl,
    authMode,
    accountIdentifier,
    password,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'AuthenticateSeerrRequest('
        'rawServerUrl: $rawServerUrl, '
        'authMode: $authMode, '
        'accountIdentifier: $accountIdentifier, '
        'password: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}
