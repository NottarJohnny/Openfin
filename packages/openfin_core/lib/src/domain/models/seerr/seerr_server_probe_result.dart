import 'package:meta/meta.dart';

import 'seerr_public_settings.dart';
import 'seerr_server_status.dart';

/// Combined result payload produced by probing a Seerr server's public status
/// and capability endpoints before authentication.
@immutable
final class SeerrServerProbeResult {
  /// Creates an immutable [SeerrServerProbeResult].
  const SeerrServerProbeResult({
    required this.canonicalServerUrl,
    required this.serverStatus,
    required this.publicSettings,
  });

  /// Canonical normalized HTTPS server base URL (without trailing `/`).
  final String canonicalServerUrl;

  /// Server version and update metadata from `GET /api/v1/status`.
  final SeerrServerStatus serverStatus;

  /// Public initialization and login capability flags from
  /// `GET /api/v1/settings/public`.
  final SeerrPublicSettings publicSettings;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrServerProbeResult &&
        other.canonicalServerUrl == canonicalServerUrl &&
        other.serverStatus == serverStatus &&
        other.publicSettings == publicSettings;
  }

  @override
  int get hashCode =>
      Object.hash(canonicalServerUrl, serverStatus, publicSettings);

  @override
  String toString() {
    return 'SeerrServerProbeResult('
        'canonicalServerUrl: $canonicalServerUrl, '
        'serverStatus: $serverStatus, '
        'publicSettings: $publicSettings'
        ')';
  }
}
