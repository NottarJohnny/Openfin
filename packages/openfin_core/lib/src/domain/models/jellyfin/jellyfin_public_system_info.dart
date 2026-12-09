import 'package:meta/meta.dart';

/// Immutable public metadata reported by a Jellyfin server via
/// `GET /System/Info/Public`.
@immutable
final class JellyfinPublicSystemInfo {
  /// Creates a [JellyfinPublicSystemInfo].
  const JellyfinPublicSystemInfo({
    required this.serverId,
    required this.serverName,
    required this.version,
    required this.productName,
    required this.isStartupWizardCompleted,
  });

  /// Unique Jellyfin server identifier (`Id`).
  final String serverId;

  /// Human-readable display name configured on the Jellyfin server.
  final String serverName;

  /// Reported Jellyfin server semantic version (for example, `10.10.7`).
  final String version;

  /// Reported product name (typically `Jellyfin Server`).
  final String productName;

  /// Whether the Jellyfin server has finished its initial setup wizard.
  final bool isStartupWizardCompleted;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinPublicSystemInfo &&
        other.serverId == serverId &&
        other.serverName == serverName &&
        other.version == version &&
        other.productName == productName &&
        other.isStartupWizardCompleted == isStartupWizardCompleted;
  }

  @override
  int get hashCode => Object.hash(
    serverId,
    serverName,
    version,
    productName,
    isStartupWizardCompleted,
  );

  @override
  String toString() {
    return 'JellyfinPublicSystemInfo('
        'serverId: $serverId, '
        'serverName: $serverName, '
        'version: $version, '
        'productName: $productName, '
        'isStartupWizardCompleted: $isStartupWizardCompleted'
        ')';
  }
}
