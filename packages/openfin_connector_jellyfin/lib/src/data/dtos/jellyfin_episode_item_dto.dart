import 'package:meta/meta.dart';

import 'jellyfin_media_source_dto.dart';

/// Raw JSON DTO representing a single Jellyfin `Episode` item returned by
/// `GET Shows/{seriesId}/Episodes` or `GET Shows/NextUp`.
@immutable
final class JellyfinEpisodeItemDto {
  /// Creates a [JellyfinEpisodeItemDto].
  JellyfinEpisodeItemDto({
    required this.id,
    required this.name,
    this.seriesId,
    this.seasonId,
    this.parentIndexNumber,
    this.indexNumber,
    this.overview,
    this.runTimeTicks,
    this.premiereDate,
    this.primaryImageTag,
    this.isPlayed = false,
    this.playedPercentage,
    this.playbackPositionTicks,
    List<JellyfinMediaSourceDto> mediaSources =
        const <JellyfinMediaSourceDto>[],
  }) : mediaSources = List<JellyfinMediaSourceDto>.unmodifiable(mediaSources);

  /// Parses a single Jellyfin episode JSON object, returning `null` when
  /// malformed or missing a non-empty `Id` or `Name`.
  static JellyfinEpisodeItemDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawName = rawJson['Name'];
    if (rawId is! String || rawId.trim().isEmpty) {
      return null;
    }
    if (rawName is! String || rawName.trim().isEmpty) {
      return null;
    }

    String? primaryImageTag;
    final Object? rawImageTags = rawJson['ImageTags'];
    if (rawImageTags is Map<Object?, Object?>) {
      primaryImageTag = _readOptionalString(rawImageTags['Primary']);
    }

    bool isPlayed = false;
    double? playedPercentage;
    int? playbackPositionTicks;
    final Object? rawUserData = rawJson['UserData'];
    if (rawUserData is Map<Object?, Object?>) {
      isPlayed = rawUserData['Played'] is bool
          ? rawUserData['Played']! as bool
          : false;
      playedPercentage = _readOptionalDouble(rawUserData['PlayedPercentage']);
      playbackPositionTicks = _readOptionalInt(
        rawUserData['PlaybackPositionTicks'],
      );
    }

    return JellyfinEpisodeItemDto(
      id: rawId.trim(),
      name: rawName.trim(),
      seriesId: _readOptionalString(rawJson['SeriesId']),
      seasonId: _readOptionalString(rawJson['SeasonId']),
      parentIndexNumber: _readOptionalInt(rawJson['ParentIndexNumber']),
      indexNumber: _readOptionalInt(rawJson['IndexNumber']),
      overview: _readOptionalString(rawJson['Overview']),
      runTimeTicks: _readOptionalInt(rawJson['RunTimeTicks']),
      premiereDate: _readOptionalString(rawJson['PremiereDate']),
      primaryImageTag: primaryImageTag,
      isPlayed: isPlayed,
      playedPercentage: playedPercentage,
      playbackPositionTicks: playbackPositionTicks,
      mediaSources: _readMediaSources(rawJson['MediaSources']),
    );
  }

  /// Unique Jellyfin episode identifier (`Id`).
  final String id;

  /// Episode display title (`Name`).
  final String name;

  /// Optional parent series identifier (`SeriesId`).
  final String? seriesId;

  /// Optional parent season identifier (`SeasonId`).
  final String? seasonId;

  /// Optional season number (`ParentIndexNumber`; `0` denotes `Specials`).
  final int? parentIndexNumber;

  /// Optional episode number within the season (`IndexNumber`).
  final int? indexNumber;

  /// Optional episode plot description (`Overview`).
  final String? overview;

  /// Optional episode runtime in Jellyfin ticks (`RunTimeTicks`).
  final int? runTimeTicks;

  /// Optional ISO-8601 premiere date (`PremiereDate`).
  final String? premiereDate;

  /// Optional `16:9` still image cache tag (`ImageTags.Primary`).
  final String? primaryImageTag;

  /// Whether the user has marked this episode watched (`UserData.Played`).
  final bool isPlayed;

  /// Optional server-computed watched percentage (`UserData.PlayedPercentage`).
  final double? playedPercentage;

  /// Optional resume offset in ticks (`UserData.PlaybackPositionTicks`).
  final int? playbackPositionTicks;

  /// Unmodifiable list of physical `MediaSources` entries attached to this
  /// episode.
  final List<JellyfinMediaSourceDto> mediaSources;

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
