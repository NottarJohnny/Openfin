import 'package:meta/meta.dart';

/// Immutable version and update metadata returned by Seerr's `GET /api/v1/status`
/// endpoint.
@immutable
final class SeerrServerStatus {
  /// Creates an immutable [SeerrServerStatus] value object.
  const SeerrServerStatus({
    required this.version,
    this.commitTag,
    this.isUpdateAvailable = false,
  });

  /// Reported Seerr, Jellyseerr, or Overseerr semantic version string.
  final String version;

  /// Optional commit tag or build revision reported by the server.
  final String? commitTag;

  /// Whether the server reports a newer upstream release is available.
  final bool isUpdateAvailable;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrServerStatus &&
        other.version == version &&
        other.commitTag == commitTag &&
        other.isUpdateAvailable == isUpdateAvailable;
  }

  @override
  int get hashCode => Object.hash(version, commitTag, isUpdateAvailable);

  @override
  String toString() {
    return 'SeerrServerStatus('
        'version: $version, '
        'commitTag: $commitTag, '
        'isUpdateAvailable: $isUpdateAvailable'
        ')';
  }
}
