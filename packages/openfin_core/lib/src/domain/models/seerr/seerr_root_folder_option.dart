import 'package:meta/meta.dart';

/// Immutable root folder option reported by a Seerr-connected Radarr or Sonarr
/// server.
@immutable
final class SeerrRootFolderOption {
  /// Creates an immutable [SeerrRootFolderOption].
  const SeerrRootFolderOption({required this.id, required this.path});

  /// Numeric Radarr/Sonarr root folder identifier.
  final int id;

  /// Filesystem path configured on the Radarr/Sonarr server (for example
  /// `/media/movies`).
  final String path;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrRootFolderOption &&
        other.id == id &&
        other.path == path;
  }

  @override
  int get hashCode => Object.hash(id, path);

  @override
  String toString() {
    return 'SeerrRootFolderOption(id: $id, path: $path)';
  }
}
