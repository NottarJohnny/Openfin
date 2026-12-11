import 'package:meta/meta.dart';

/// Raw JSON DTO representing a Radarr or Sonarr server returned by Seerr's
/// `GET api/v1/service/radarr` (list summary) and
/// `GET api/v1/service/radarr/{serverId}` (detail payload with `profiles` and
/// `rootFolders`), as well as the equivalent Sonarr endpoints.
@immutable
final class SeerrArrServerDto {
  /// Creates a [SeerrArrServerDto].
  SeerrArrServerDto({
    required this.id,
    required this.name,
    this.is4k = false,
    this.isDefault = false,
    this.activeProfileId,
    this.activeDirectory,
    List<({int id, String name})> profiles = const <({int id, String name})>[],
    List<({int id, String path})> rootFolders =
        const <({int id, String path})>[],
  }) : profiles = List<({int id, String name})>.unmodifiable(profiles),
       rootFolders = List<({int id, String path})>.unmodifiable(rootFolders);

  /// Parses a summary server JSON object from `GET api/v1/service/radarr` or
  /// `GET api/v1/service/sonarr`, returning `null` when missing a numeric `id`.
  static SeerrArrServerDto? tryFromSummaryJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['id'];
    if (rawId is! num) {
      return null;
    }
    final int serverId = rawId.toInt();

    final String name =
        _readOptionalString(rawJson['name']) ?? 'Server $serverId';

    return SeerrArrServerDto(
      id: serverId,
      name: name,
      is4k: rawJson['is4k'] is bool ? rawJson['is4k']! as bool : false,
      isDefault: rawJson['isDefault'] is bool
          ? rawJson['isDefault']! as bool
          : false,
      activeProfileId: _readOptionalInt(rawJson['activeProfileId']),
      activeDirectory: _readOptionalString(rawJson['activeDirectory']),
    );
  }

  /// Parses a detailed server JSON object from
  /// `GET api/v1/service/radarr/{serverId}` or
  /// `GET api/v1/service/sonarr/{serverId}`, merging nested `server`,
  /// `profiles`, and `rootFolders` with an optional [fallbackSummary].
  static SeerrArrServerDto? tryFromDetailJson(
    Object? rawJson, {
    SeerrArrServerDto? fallbackSummary,
  }) {
    if (rawJson is! Map<Object?, Object?>) {
      return fallbackSummary;
    }

    final SeerrArrServerDto? serverPart =
        tryFromSummaryJson(rawJson['server']) ?? fallbackSummary;
    if (serverPart == null) {
      return null;
    }

    final List<({int id, String name})> parsedProfiles =
        <({int id, String name})>[];
    final Object? rawProfiles = rawJson['profiles'];
    if (rawProfiles is List<Object?>) {
      for (final Object? entry in rawProfiles) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final Object? rawProfileId = entry['id'];
        final String? profileName = _readOptionalString(entry['name']);
        if (rawProfileId is num && profileName != null) {
          parsedProfiles.add((id: rawProfileId.toInt(), name: profileName));
        }
      }
    }

    final List<({int id, String path})> parsedRootFolders =
        <({int id, String path})>[];
    final Object? rawRootFolders = rawJson['rootFolders'];
    if (rawRootFolders is List<Object?>) {
      for (final Object? entry in rawRootFolders) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final Object? rawFolderId = entry['id'];
        final String? folderPath = _readOptionalString(entry['path']);
        if (rawFolderId is num && folderPath != null) {
          parsedRootFolders.add((id: rawFolderId.toInt(), path: folderPath));
        }
      }
    }

    return SeerrArrServerDto(
      id: serverPart.id,
      name: serverPart.name,
      is4k: serverPart.is4k,
      isDefault: serverPart.isDefault,
      activeProfileId: serverPart.activeProfileId,
      activeDirectory: serverPart.activeDirectory,
      profiles: parsedProfiles,
      rootFolders: parsedRootFolders,
    );
  }

  /// Numeric Seerr *arr server identifier (`id`).
  final int id;

  /// Display name of the Radarr/Sonarr server (`name`).
  final String name;

  /// Whether this server is a 4K target (`is4k`).
  final bool is4k;

  /// Whether this server is the default for its tier (`isDefault`).
  final bool isDefault;

  /// Optional default quality profile ID (`activeProfileId`).
  final int? activeProfileId;

  /// Optional default root folder path (`activeDirectory`).
  final String? activeDirectory;

  /// Unmodifiable list of quality profile tuples (`id`, `name`).
  final List<({int id, String name})> profiles;

  /// Unmodifiable list of root folder tuples (`id`, `path`).
  final List<({int id, String path})> rootFolders;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }

  static int? _readOptionalInt(Object? rawValue) {
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }
}
