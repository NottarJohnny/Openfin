import 'package:meta/meta.dart';

import '../../models/credentials/seerr_session_credentials.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to file a Seerr issue (`POST /api/v1/issue`), such as
/// a standard user's pre-filled *"Removal request"* when the user lacks
/// Admin / Manage Requests permissions for direct media deletion.
///
/// ### Security Invariant
/// [toString] always replaces [sessionCredential] with
/// [SeerrSessionCredentials.redactedSecretPlaceholder] (`<redacted>`).
@immutable
final class CreateSeerrIssueRequest extends BaseRequest {
  /// Creates a [CreateSeerrIssueRequest].
  const CreateSeerrIssueRequest({
    required this.serverUrl,
    required this.sessionCredential,
    required this.mediaId,
    required this.message,
    this.issueType = defaultOtherIssueType,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.create);

  /// Seerr issue type code `4` (`OTHER`), used for removal-request issues.
  static const int defaultOtherIssueType = 4;

  /// Canonical HTTPS Seerr server base URL.
  final String serverUrl;

  /// Persisted Seerr `connect.sid=<value>` cookie header value.
  final String sessionCredential;

  /// Seerr internal `mediaInfo.id` that the issue is filed against.
  final int mediaId;

  /// Seerr numeric issue category (`1` = Video, `2` = Audio, `3` = Subtitle,
  /// `4` = Other).
  final int issueType;

  /// Human-readable issue message body submitted to Seerr.
  final String message;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CreateSeerrIssueRequest &&
        other.serverUrl == serverUrl &&
        other.sessionCredential == sessionCredential &&
        other.mediaId == mediaId &&
        other.issueType == issueType &&
        other.message == message &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    serverUrl,
    sessionCredential,
    mediaId,
    issueType,
    message,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'CreateSeerrIssueRequest('
        'serverUrl: $serverUrl, '
        'sessionCredential: ${SeerrSessionCredentials.redactedSecretPlaceholder}, '
        'mediaId: $mediaId, '
        'issueType: $issueType, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}
