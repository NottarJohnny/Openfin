import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used by Seerr Administrators / Request Managers to remove
/// a media record (`DELETE /api/v1/media/{mediaId}`) and optionally delete its
/// underlying files in Radarr/Sonarr (`DELETE /api/v1/media/{mediaId}/file`).
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class DeleteSeerrMediaRequest extends BaseRequest {
  /// Creates a [DeleteSeerrMediaRequest].
  const DeleteSeerrMediaRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaId,
    this.deleteFiles = false,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.delete);

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Seerr internal `mediaInfo.id` identifying the media record to delete.
  final int mediaId;

  /// When `true`, deletes files from Radarr/Sonarr via
  /// `DELETE /api/v1/media/{mediaId}/file` prior to removing the Seerr record.
  final bool deleteFiles;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DeleteSeerrMediaRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaId == mediaId &&
        other.deleteFiles == deleteFiles &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    mediaId,
    deleteFiles,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'DeleteSeerrMediaRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaId: $mediaId, '
        'deleteFiles: $deleteFiles, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}
