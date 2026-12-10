import 'package:meta/meta.dart';

import 'seerr_quality_profile_option.dart';
import 'seerr_root_folder_option.dart';

/// Immutable configuration descriptor for a Radarr or Sonarr server exposed by
/// Seerr (`/api/v1/service/radarr` and `/api/v1/service/sonarr`), including its
/// selectable quality profiles and root folders.
@immutable
final class SeerrArrServerConfig {
  /// Creates an immutable [SeerrArrServerConfig].
  SeerrArrServerConfig({
    required this.id,
    required this.name,
    this.is4k = false,
    this.isDefault = false,
    this.activeProfileId,
    this.activeDirectory,
    Iterable<SeerrQualityProfileOption> profiles =
        const <SeerrQualityProfileOption>[],
    Iterable<SeerrRootFolderOption> rootFolders =
        const <SeerrRootFolderOption>[],
  }) : profiles = List<SeerrQualityProfileOption>.unmodifiable(profiles),
       rootFolders = List<SeerrRootFolderOption>.unmodifiable(rootFolders);

  /// Numeric Seerr *arr server identifier.
  final int id;

  /// Display name configured for this Radarr/Sonarr server in Seerr.
  final String name;

  /// Whether this server is configured as a 4K target in Seerr.
  final bool is4k;

  /// Whether this server is marked as the default target for its resolution
  /// tier.
  final bool isDefault;

  /// Optional default quality profile ID pre-selected for this server.
  final int? activeProfileId;

  /// Optional default root folder path pre-selected for this server.
  final String? activeDirectory;

  /// Unmodifiable list of selectable quality profiles on this server.
  final List<SeerrQualityProfileOption> profiles;

  /// Unmodifiable list of selectable root folders on this server.
  final List<SeerrRootFolderOption> rootFolders;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SeerrArrServerConfig &&
        other.id == id &&
        other.name == name &&
        other.is4k == is4k &&
        other.isDefault == isDefault &&
        other.activeProfileId == activeProfileId &&
        other.activeDirectory == activeDirectory &&
        _areListsEqual<SeerrQualityProfileOption>(other.profiles, profiles) &&
        _areListsEqual<SeerrRootFolderOption>(other.rootFolders, rootFolders);
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    is4k,
    isDefault,
    activeProfileId,
    activeDirectory,
    Object.hashAll(profiles),
    Object.hashAll(rootFolders),
  );

  @override
  String toString() {
    return 'SeerrArrServerConfig('
        'id: $id, '
        'name: $name, '
        'is4k: $is4k, '
        'isDefault: $isDefault, '
        'profilesCount: ${profiles.length}, '
        'rootFoldersCount: ${rootFolders.length}'
        ')';
  }

  static bool _areListsEqual<T>(List<T> first, List<T> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int itemIndex = 0; itemIndex < first.length; itemIndex += 1) {
      if (first[itemIndex] != second[itemIndex]) {
        return false;
      }
    }
    return true;
  }
}
