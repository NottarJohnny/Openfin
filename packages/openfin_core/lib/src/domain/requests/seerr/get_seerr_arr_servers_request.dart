import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../models/seerr/seerr_arr_server_type.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to fetch Radarr or Sonarr server configurations,
/// quality profiles, and root folders from Seerr
/// (`/api/v1/service/radarr` or `/api/v1/service/sonarr`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class GetSeerrArrServersRequest extends BaseRequest {
  /// Creates a [GetSeerrArrServersRequest].
  const GetSeerrArrServersRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.serverType,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.fetch);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Target *arr service type (`radarr` for movies, `sonarr` for TV series).
  final SeerrArrServerType serverType;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetSeerrArrServersRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.serverType == serverType &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    serverType,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'GetSeerrArrServersRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'serverType: $serverType, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}
