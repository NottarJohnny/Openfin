import 'package:meta/meta.dart';

import 'jellyfin_media_source_dto.dart';
import 'jellyfin_media_stream_dto.dart';
import 'jellyfin_person_dto.dart';
import 'jellyfin_remote_trailer_dto.dart';

/// Raw JSON DTO representing a full Jellyfin Movie or Series detail payload
/// returned by `GET Users/{userId}/Items/{itemId}`.
@immutable
final class JellyfinMediaDetailDto {
  /// Creates a [JellyfinMediaDetailDto].
  JellyfinMediaDetailDto({
    required this.id,
    required this.name,
    this.type,
    List<String> taglines = const <String>[],
    this.overview,
    this.primaryImageTag,
    List<String> backdropImageTags = const <String>[],
    this.productionYear,
    this.endDate,
    this.runTimeTicks,
    this.childCount,
    this.communityRating,
    this.officialRating,
    this.status,
    List<String> genres = const <String>[],
    Map<String, String> providerIds = const <String, String>{},
    List<JellyfinMediaStreamDto> mediaStreams =
        const <JellyfinMediaStreamDto>[],
    List<JellyfinMediaSourceDto> mediaSources =
        const <JellyfinMediaSourceDto>[],
    this.isFavorite = false,
    this.isPlayed = false,
    this.unplayedItemCount,
    this.playedPercentage,
    this.playbackPositionTicks,
    this.localTrailerCount = 0,
    List<JellyfinRemoteTrailerDto> remoteTrailers =
        const <JellyfinRemoteTrailerDto>[],
    List<JellyfinPersonDto> people = const <JellyfinPersonDto>[],
    List<String> studios = const <String>[],
  }) : taglines = List<String>.unmodifiable(taglines),
       backdropImageTags = List<String>.unmodifiable(backdropImageTags),
       genres = List<String>.unmodifiable(genres),
       providerIds = Map<String, String>.unmodifiable(providerIds),
       mediaStreams = List<JellyfinMediaStreamDto>.unmodifiable(mediaStreams),
       mediaSources = List<JellyfinMediaSourceDto>.unmodifiable(mediaSources),
       remoteTrailers = List<JellyfinRemoteTrailerDto>.unmodifiable(
         remoteTrailers,
       ),
       people = List<JellyfinPersonDto>.unmodifiable(people),
       studios = List<String>.unmodifiable(studios);

  /// Parses a Jellyfin item detail JSON object.
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON object or omits a
  /// non-empty `Id` or `Name`.
  factory JellyfinMediaDetailDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin media detail response is not a JSON object.',
      );
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];
    if (rawId is! String || rawId.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin media detail response is missing a non-empty Id.',
      );
    }
    if (rawName is! String || rawName.trim().isEmpty) {
      throw const FormatException(
        'Jellyfin media detail response is missing a non-empty Name.',
      );
    }

    final List<String> parsedTaglines = _readStringList(rawJson['Taglines']);
    final List<String> parsedBackdropTags = _readStringList(
      rawJson['BackdropImageTags'],
    );
    final List<String> parsedGenres = _readStringList(rawJson['Genres']);
    final Map<String, String> parsedProviderIds = _readProviderIds(
      rawJson['ProviderIds'],
    );
    final List<JellyfinMediaStreamDto> parsedMediaStreams = _readMediaStreams(
      rawJson,
    );
    final List<JellyfinMediaSourceDto> parsedMediaSources = _readMediaSources(
      rawJson['MediaSources'],
    );

    String? primaryImageTag;
    final Object? rawImageTags = rawJson['ImageTags'];
    if (rawImageTags is Map<Object?, Object?>) {
      primaryImageTag = _readOptionalString(rawImageTags['Primary']);
    }

    bool isFavorite = false;
    bool isPlayed = false;
    int? unplayedItemCount;
    double? playedPercentage;
    int? playbackPositionTicks;
    final Object? rawUserData = rawJson['UserData'];
    if (rawUserData is Map<Object?, Object?>) {
      isFavorite = rawUserData['IsFavorite'] is bool
          ? rawUserData['IsFavorite']! as bool
          : false;
      isPlayed = rawUserData['Played'] is bool
          ? rawUserData['Played']! as bool
          : false;
      unplayedItemCount = _readOptionalInt(rawUserData['UnplayedItemCount']);
      playedPercentage = _readOptionalDouble(rawUserData['PlayedPercentage']);
      playbackPositionTicks = _readOptionalInt(
        rawUserData['PlaybackPositionTicks'],
      );
    }

    return JellyfinMediaDetailDto(
      id: rawId.trim(),
      name: rawName.trim(),
      type: _readOptionalString(rawJson['Type']),
      taglines: parsedTaglines,
      overview: _readOptionalString(rawJson['Overview']),
      primaryImageTag: primaryImageTag,
      backdropImageTags: parsedBackdropTags,
      productionYear: _readOptionalInt(rawJson['ProductionYear']),
      endDate: _readOptionalString(rawJson['EndDate']),
      runTimeTicks: _readOptionalInt(rawJson['RunTimeTicks']),
      childCount: _readOptionalInt(rawJson['ChildCount']),
      communityRating: _readOptionalDouble(rawJson['CommunityRating']),
      officialRating: _readOptionalString(rawJson['OfficialRating']),
      status: _readOptionalString(rawJson['Status']),
      genres: parsedGenres,
      providerIds: parsedProviderIds,
      mediaStreams: parsedMediaStreams,
      mediaSources: parsedMediaSources,
      isFavorite: isFavorite,
      isPlayed: isPlayed,
      unplayedItemCount: unplayedItemCount,
      playedPercentage: playedPercentage,
      playbackPositionTicks: playbackPositionTicks,
      localTrailerCount: _readOptionalInt(rawJson['LocalTrailerCount']) ?? 0,
      remoteTrailers: _readRemoteTrailers(rawJson['RemoteTrailers']),
      people: _readPeople(rawJson['People']),
      studios: _readStudios(rawJson['Studios']),
    );
  }

  /// Unique Jellyfin item identifier (`Id`).
  final String id;

  /// Display title (`Name`).
  final String name;

  /// Optional Jellyfin item type (`Movie`, `Series`, etc.).
  final String? type;

  /// Unmodifiable list of taglines (`Taglines`).
  final List<String> taglines;

  /// Optional synopsis (`Overview`).
  final String? overview;

  /// Optional primary poster cache tag (`ImageTags.Primary`).
  final String? primaryImageTag;

  /// Unmodifiable list of backdrop image cache tags (`BackdropImageTags`).
  final List<String> backdropImageTags;

  /// Optional four-digit production/premiere year (`ProductionYear`).
  final int? productionYear;

  /// Optional ISO-8601 end date (`EndDate`).
  final String? endDate;

  /// Optional total or average episode runtime in Jellyfin ticks
  /// (`RunTimeTicks`).
  final int? runTimeTicks;

  /// Optional season count on series items (`ChildCount`).
  final int? childCount;

  /// Optional community rating (`CommunityRating`).
  final double? communityRating;

  /// Optional age certification / content rating (`OfficialRating`).
  final String? officialRating;

  /// Optional series broadcast status (`Status`, e.g. `Continuing`, `Ended`).
  final String? status;

  /// Unmodifiable list of genre names (`Genres`).
  final List<String> genres;

  /// Unmodifiable map of external provider IDs (`ProviderIds`).
  final Map<String, String> providerIds;

  /// Unmodifiable list of technical media streams from `MediaSources[0]` or
  /// top-level `MediaStreams`.
  final List<JellyfinMediaStreamDto> mediaStreams;

  /// Unmodifiable list of physical `MediaSources` entries attached to this
  /// item.
  final List<JellyfinMediaSourceDto> mediaSources;

  /// Whether the user has favorited this item (`UserData.IsFavorite`).
  final bool isFavorite;

  /// Whether the user has marked this item played (`UserData.Played`).
  final bool isPlayed;

  /// Optional count of unplayed episodes (`UserData.UnplayedItemCount`).
  final int? unplayedItemCount;

  /// Optional server-computed watched percentage (`UserData.PlayedPercentage`).
  final double? playedPercentage;

  /// Optional resume offset in ticks (`UserData.PlaybackPositionTicks`).
  final int? playbackPositionTicks;

  /// Number of server-hosted Local Trailers (`LocalTrailerCount`).
  final int localTrailerCount;

  /// Unmodifiable list of remote trailers (`RemoteTrailers[]`).
  final List<JellyfinRemoteTrailerDto> remoteTrailers;

  /// Unmodifiable list of credited people (`People[]`).
  final List<JellyfinPersonDto> people;

  /// Unmodifiable list of studio names (`Studios[].Name`).
  final List<String> studios;

  /// Extracts `MediaStreams` preferring the primary `MediaSources[0]` entry
  /// (which reflects the active media file on multi-version items) and falling
  /// back to the top-level `MediaStreams` array when `MediaSources` is absent.
  static List<JellyfinMediaStreamDto> _readMediaStreams(
    Map<Object?, Object?> rawJson,
  ) {
    final Object? rawMediaSources = rawJson['MediaSources'];
    if (rawMediaSources is List<Object?> && rawMediaSources.isNotEmpty) {
      final Object? firstSource = rawMediaSources.first;
      if (firstSource is Map<Object?, Object?>) {
        final List<JellyfinMediaStreamDto> sourceStreams = _parseStreamList(
          firstSource['MediaStreams'],
        );
        if (sourceStreams.isNotEmpty) {
          return sourceStreams;
        }
      }
    }

    return _parseStreamList(rawJson['MediaStreams']);
  }

  static List<JellyfinMediaSourceDto> _readMediaSources(
    Object? rawMediaSources,
  ) {
    if (rawMediaSources is! List<Object?>) {
      return const <JellyfinMediaSourceDto>[];
    }
    final List<JellyfinMediaSourceDto> parsed = <JellyfinMediaSourceDto>[];
    for (final Object? entry in rawMediaSources) {
      final JellyfinMediaSourceDto? sourceDto =
          JellyfinMediaSourceDto.tryFromJson(entry);
      if (sourceDto != null) {
        parsed.add(sourceDto);
      }
    }
    return parsed;
  }

  static List<JellyfinRemoteTrailerDto> _readRemoteTrailers(
    Object? rawRemoteTrailers,
  ) {
    if (rawRemoteTrailers is! List<Object?>) {
      return const <JellyfinRemoteTrailerDto>[];
    }
    final List<JellyfinRemoteTrailerDto> parsed = <JellyfinRemoteTrailerDto>[];
    for (final Object? entry in rawRemoteTrailers) {
      final JellyfinRemoteTrailerDto? trailerDto =
          JellyfinRemoteTrailerDto.tryFromJson(entry);
      if (trailerDto != null) {
        parsed.add(trailerDto);
      }
    }
    return parsed;
  }

  static List<JellyfinPersonDto> _readPeople(Object? rawPeople) {
    if (rawPeople is! List<Object?>) {
      return const <JellyfinPersonDto>[];
    }
    final List<JellyfinPersonDto> parsed = <JellyfinPersonDto>[];
    for (final Object? entry in rawPeople) {
      final JellyfinPersonDto? personDto = JellyfinPersonDto.tryFromJson(entry);
      if (personDto != null) {
        parsed.add(personDto);
      }
    }
    return parsed;
  }

  static List<String> _readStudios(Object? rawStudios) {
    if (rawStudios is! List<Object?>) {
      return const <String>[];
    }
    final List<String> parsed = <String>[];
    for (final Object? entry in rawStudios) {
      if (entry is Map<Object?, Object?>) {
        final String? studioName = _readOptionalString(entry['Name']);
        if (studioName != null) {
          parsed.add(studioName);
        }
      } else if (entry is String && entry.trim().isNotEmpty) {
        parsed.add(entry.trim());
      }
    }
    return parsed;
  }

  static List<JellyfinMediaStreamDto> _parseStreamList(Object? rawStreams) {
    if (rawStreams is! List<Object?>) {
      return const <JellyfinMediaStreamDto>[];
    }
    final List<JellyfinMediaStreamDto> parsed = <JellyfinMediaStreamDto>[];
    for (final Object? entry in rawStreams) {
      final JellyfinMediaStreamDto? streamDto =
          JellyfinMediaStreamDto.tryFromJson(entry);
      if (streamDto != null) {
        parsed.add(streamDto);
      }
    }
    return parsed;
  }

  static List<String> _readStringList(Object? rawList) {
    if (rawList is! List<Object?>) {
      return const <String>[];
    }
    final List<String> values = <String>[];
    for (final Object? entry in rawList) {
      if (entry is String && entry.trim().isNotEmpty) {
        values.add(entry.trim());
      }
    }
    return values;
  }

  static Map<String, String> _readProviderIds(Object? rawProviderIds) {
    if (rawProviderIds is! Map<Object?, Object?>) {
      return const <String, String>{};
    }
    final Map<String, String> parsed = <String, String>{};
    for (final MapEntry<Object?, Object?> entry in rawProviderIds.entries) {
      final Object? rawKey = entry.key;
      final Object? rawValue = entry.value;
      if (rawKey is String &&
          rawKey.trim().isNotEmpty &&
          rawValue is String &&
          rawValue.trim().isNotEmpty) {
        parsed[rawKey.trim()] = rawValue.trim();
      }
    }
    return parsed;
  }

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

  static double? _readOptionalDouble(Object? rawValue) {
    if (rawValue is num) {
      return rawValue.toDouble();
    }
    return null;
  }
}
