import 'package:meta/meta.dart';

import 'seerr_cast_member_dto.dart';
import 'seerr_crew_member_dto.dart';
import 'seerr_media_request_dto.dart';
import 'seerr_related_video_dto.dart';
import 'seerr_season_summary_dto.dart';

/// Raw JSON DTO representing a full Seerr Movie or TV Series detail payload
/// returned by `GET api/v1/movie/{id}` or `GET api/v1/tv/{id}`.
@immutable
final class SeerrMediaDetailDto {
  /// Creates a [SeerrMediaDetailDto].
  SeerrMediaDetailDto({
    required this.id,
    this.imdbId,
    this.mediaInfoId,
    this.mediaInfoStatus,
    this.onUserWatchlist = false,
    this.title,
    this.name,
    this.tagline,
    this.overview,
    this.posterPath,
    this.backdropPath,
    this.releaseDate,
    this.firstAirDate,
    this.lastAirDate,
    this.runtime,
    List<int> episodeRunTime = const <int>[],
    this.numberOfSeasons,
    this.voteAverage,
    this.contentRating,
    this.status,
    List<String> genres = const <String>[],
    this.originalLanguage,
    List<String> spokenLanguages = const <String>[],
    List<SeerrMediaRequestDto> requests = const <SeerrMediaRequestDto>[],
    List<SeerrSeasonSummaryDto> seasons = const <SeerrSeasonSummaryDto>[],
    List<SeerrRelatedVideoDto> relatedVideos = const <SeerrRelatedVideoDto>[],
    List<String> createdBy = const <String>[],
    List<String> networks = const <String>[],
    List<String> productionCompanies = const <String>[],
    List<SeerrCrewMemberDto> crew = const <SeerrCrewMemberDto>[],
    List<SeerrCastMemberDto> cast = const <SeerrCastMemberDto>[],
  }) : episodeRunTime = List<int>.unmodifiable(episodeRunTime),
       genres = List<String>.unmodifiable(genres),
       spokenLanguages = List<String>.unmodifiable(spokenLanguages),
       requests = List<SeerrMediaRequestDto>.unmodifiable(requests),
       seasons = List<SeerrSeasonSummaryDto>.unmodifiable(seasons),
       relatedVideos = List<SeerrRelatedVideoDto>.unmodifiable(relatedVideos),
       createdBy = List<String>.unmodifiable(createdBy),
       networks = List<String>.unmodifiable(networks),
       productionCompanies = List<String>.unmodifiable(productionCompanies),
       crew = List<SeerrCrewMemberDto>.unmodifiable(crew),
       cast = List<SeerrCastMemberDto>.unmodifiable(cast);

  /// Parses a Seerr movie or TV detail JSON object, throwing a
  /// [FormatException] when malformed or missing a numeric `id`.
  factory SeerrMediaDetailDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Seerr media detail response is not a JSON object.',
      );
    }

    final Object? rawId = rawJson['id'];
    if (rawId is! num) {
      throw const FormatException(
        'Seerr media detail response is missing a numeric id.',
      );
    }

    final String? imdbId = _extractImdbId(rawJson);
    final ({
      int? mediaInfoId,
      int? mediaInfoStatus,
      List<SeerrMediaRequestDto> requests,
      Map<int, int> seasonStatuses,
    })
    mediaInfo = _extractMediaInfo(rawJson['mediaInfo']);

    final List<SeerrSeasonSummaryDto> parsedSeasons = _extractSeasons(
      rawSeasons: rawJson['seasons'],
      seasonStatuses: mediaInfo.seasonStatuses,
    );
    final ({List<SeerrCrewMemberDto> crew, List<SeerrCastMemberDto> cast})
    parsedCredits = _extractCredits(rawJson['credits']);

    return SeerrMediaDetailDto(
      id: rawId.toInt(),
      imdbId: imdbId,
      mediaInfoId: mediaInfo.mediaInfoId,
      mediaInfoStatus: mediaInfo.mediaInfoStatus,
      onUserWatchlist: rawJson['onUserWatchlist'] == true,
      title: _readOptionalString(rawJson['title']),
      name: _readOptionalString(rawJson['name']),
      tagline: _readOptionalString(rawJson['tagline']),
      overview: _readOptionalString(rawJson['overview']),
      posterPath: _readOptionalString(rawJson['posterPath']),
      backdropPath: _readOptionalString(rawJson['backdropPath']),
      releaseDate: _readOptionalString(rawJson['releaseDate']),
      firstAirDate: _readOptionalString(rawJson['firstAirDate']),
      lastAirDate: _readOptionalString(rawJson['lastAirDate']),
      runtime: _readOptionalInt(rawJson['runtime']),
      episodeRunTime: _readPositiveIntList(rawJson['episodeRunTime']),
      numberOfSeasons: _readOptionalInt(rawJson['numberOfSeasons']),
      voteAverage: _readOptionalDouble(rawJson['voteAverage']),
      contentRating: _extractContentRating(rawJson),
      status: _readOptionalString(rawJson['status']),
      genres: _extractGenreNames(rawJson['genres']),
      originalLanguage: _readOptionalString(rawJson['originalLanguage']),
      spokenLanguages: _extractSpokenLanguages(rawJson['spokenLanguages']),
      requests: mediaInfo.requests,
      seasons: parsedSeasons,
      relatedVideos: _extractRelatedVideos(rawJson['relatedVideos']),
      createdBy: _extractNamedObjectList(rawJson['createdBy']),
      networks: _extractNamedObjectList(rawJson['networks']),
      productionCompanies: _extractNamedObjectList(
        rawJson['productionCompanies'],
      ),
      crew: parsedCredits.crew,
      cast: parsedCredits.cast,
    );
  }

  /// Numeric TMDB identifier (`id`).
  final int id;

  /// Optional IMDb identifier (`externalIds.imdbId` or top-level `imdbId`).
  final String? imdbId;

  /// Optional Seerr internal `mediaInfo.id`.
  final int? mediaInfoId;

  /// Optional Seerr overall `mediaInfo.status` integer code.
  final int? mediaInfoStatus;

  /// Whether Seerr reported `onUserWatchlist: true` for the signed-in user.
  final bool onUserWatchlist;

  /// Movie title (`title`).
  final String? title;

  /// TV series title (`name`).
  final String? name;

  /// Optional tagline (`tagline`).
  final String? tagline;

  /// Optional synopsis (`overview`).
  final String? overview;

  /// Optional TMDB relative poster path (`posterPath`).
  final String? posterPath;

  /// Optional TMDB relative backdrop path (`backdropPath`).
  final String? backdropPath;

  /// Optional movie release date (`releaseDate`).
  final String? releaseDate;

  /// Optional TV first-air date (`firstAirDate`).
  final String? firstAirDate;

  /// Optional TV last-air date (`lastAirDate`).
  final String? lastAirDate;

  /// Optional movie runtime in minutes (`runtime`).
  final int? runtime;

  /// Unmodifiable list of TV episode runtimes in minutes (`episodeRunTime`).
  final List<int> episodeRunTime;

  /// Optional total number of non-special seasons (`numberOfSeasons`).
  final int? numberOfSeasons;

  /// Optional TMDB vote average (`voteAverage`).
  final double? voteAverage;

  /// Optional age certification / content rating extracted from movie
  /// `releases` or TV `contentRatings`.
  final String? contentRating;

  /// Optional series broadcast status (`status`, e.g. `Returning Series`).
  final String? status;

  /// Unmodifiable list of genre names (`genres[].name`).
  final List<String> genres;

  /// Optional ISO 639-1 original language code (`originalLanguage`).
  final String? originalLanguage;

  /// Unmodifiable list of ISO 639-1 spoken language codes
  /// (`spokenLanguages[].iso_639_1`).
  final List<String> spokenLanguages;

  /// Unmodifiable list of requests from `mediaInfo.requests[]`.
  final List<SeerrMediaRequestDto> requests;

  /// Unmodifiable list of TV seasons merged with `mediaInfo.seasons[]` status.
  final List<SeerrSeasonSummaryDto> seasons;

  /// Unmodifiable list of raw `relatedVideos[]` entries returned by Seerr.
  final List<SeerrRelatedVideoDto> relatedVideos;

  /// Unmodifiable list of TV series creator names (`createdBy[].name`).
  final List<String> createdBy;

  /// Unmodifiable list of TV broadcast network names (`networks[].name`).
  final List<String> networks;

  /// Unmodifiable list of production company names
  /// (`productionCompanies[].name`).
  final List<String> productionCompanies;

  /// Unmodifiable list of crew entries (`credits.crew[]`).
  final List<SeerrCrewMemberDto> crew;

  /// Unmodifiable list of cast entries (`credits.cast[]`).
  final List<SeerrCastMemberDto> cast;

  static String? _extractImdbId(Map<Object?, Object?> rawJson) {
    final Object? rawExternalIds = rawJson['externalIds'];
    if (rawExternalIds is Map<Object?, Object?>) {
      final String? nestedImdb = _readOptionalString(rawExternalIds['imdbId']);
      if (nestedImdb != null) {
        return nestedImdb;
      }
    }
    return _readOptionalString(rawJson['imdbId']);
  }

  static ({
    int? mediaInfoId,
    int? mediaInfoStatus,
    List<SeerrMediaRequestDto> requests,
    Map<int, int> seasonStatuses,
  })
  _extractMediaInfo(Object? rawMediaInfo) {
    if (rawMediaInfo is! Map<Object?, Object?>) {
      return (
        mediaInfoId: null,
        mediaInfoStatus: null,
        requests: const <SeerrMediaRequestDto>[],
        seasonStatuses: const <int, int>{},
      );
    }

    final int? mediaInfoId = _readOptionalInt(rawMediaInfo['id']);
    final int? mediaInfoStatus = _readOptionalInt(rawMediaInfo['status']);

    final List<SeerrMediaRequestDto> requests = <SeerrMediaRequestDto>[];
    final Object? rawRequests = rawMediaInfo['requests'];
    if (rawRequests is List<Object?>) {
      for (final Object? entry in rawRequests) {
        final SeerrMediaRequestDto? parsed = SeerrMediaRequestDto.tryFromJson(
          entry,
        );
        if (parsed != null) {
          requests.add(parsed);
        }
      }
    }

    final Map<int, int> seasonStatuses = <int, int>{};
    final Object? rawMediaSeasons = rawMediaInfo['seasons'];
    if (rawMediaSeasons is List<Object?>) {
      for (final Object? entry in rawMediaSeasons) {
        if (entry is! Map<Object?, Object?>) {
          continue;
        }
        final Object? rawSeasonNumber = entry['seasonNumber'];
        final Object? rawStatus = entry['status'];
        if (rawSeasonNumber is num && rawStatus is num) {
          seasonStatuses[rawSeasonNumber.toInt()] = rawStatus.toInt();
        }
      }
    }

    return (
      mediaInfoId: mediaInfoId,
      mediaInfoStatus: mediaInfoStatus,
      requests: requests,
      seasonStatuses: seasonStatuses,
    );
  }

  static List<SeerrSeasonSummaryDto> _extractSeasons({
    required Object? rawSeasons,
    required Map<int, int> seasonStatuses,
  }) {
    if (rawSeasons is! List<Object?>) {
      return const <SeerrSeasonSummaryDto>[];
    }
    final List<SeerrSeasonSummaryDto> parsedSeasons = <SeerrSeasonSummaryDto>[];
    for (final Object? entry in rawSeasons) {
      if (entry is! Map<Object?, Object?>) {
        continue;
      }
      final Object? rawSeasonNumber = entry['seasonNumber'];
      final int? status = rawSeasonNumber is num
          ? seasonStatuses[rawSeasonNumber.toInt()]
          : null;
      final SeerrSeasonSummaryDto? dto = SeerrSeasonSummaryDto.tryFromJson(
        entry,
        mediaInfoStatus: status,
      );
      if (dto != null) {
        parsedSeasons.add(dto);
      }
    }
    return parsedSeasons;
  }

  static List<SeerrRelatedVideoDto> _extractRelatedVideos(
    Object? rawRelatedVideos,
  ) {
    if (rawRelatedVideos is! List<Object?>) {
      return const <SeerrRelatedVideoDto>[];
    }
    final List<SeerrRelatedVideoDto> parsedVideos = <SeerrRelatedVideoDto>[];
    for (final Object? entry in rawRelatedVideos) {
      final SeerrRelatedVideoDto? videoDto = SeerrRelatedVideoDto.tryFromJson(
        entry,
      );
      if (videoDto != null) {
        parsedVideos.add(videoDto);
      }
    }
    return parsedVideos;
  }

  /// Extracts a single displayable age certification from either Seerr's TV
  /// `contentRatings.results` or Movie `releases.results`, preferring `US` and
  /// falling back to the first non-empty certification available.
  static String? _extractContentRating(Map<Object?, Object?> rawJson) {
    final Object? rawContentRatings = rawJson['contentRatings'];
    if (rawContentRatings is Map<Object?, Object?>) {
      final Object? rawResults = rawContentRatings['results'];
      if (rawResults is List<Object?>) {
        String? fallbackRating;
        for (final Object? entry in rawResults) {
          if (entry is! Map<Object?, Object?>) {
            continue;
          }
          final String? rating = _readOptionalString(entry['rating']);
          if (rating == null) {
            continue;
          }
          final String? countryCode = _readOptionalString(entry['iso_3166_1']);
          if (countryCode?.toUpperCase() == 'US') {
            return rating;
          }
          fallbackRating ??= rating;
        }
        if (fallbackRating != null) {
          return fallbackRating;
        }
      }
    }

    final Object? rawReleases = rawJson['releases'];
    if (rawReleases is Map<Object?, Object?>) {
      final Object? rawResults = rawReleases['results'];
      if (rawResults is List<Object?>) {
        String? fallbackCertification;
        for (final Object? entry in rawResults) {
          if (entry is! Map<Object?, Object?>) {
            continue;
          }
          final String? certification = _extractFirstCertification(
            entry['release_dates'],
          );
          if (certification == null) {
            continue;
          }
          final String? countryCode = _readOptionalString(entry['iso_3166_1']);
          if (countryCode?.toUpperCase() == 'US') {
            return certification;
          }
          fallbackCertification ??= certification;
        }
        if (fallbackCertification != null) {
          return fallbackCertification;
        }
      }
    }

    return null;
  }

  static String? _extractFirstCertification(Object? rawReleaseDates) {
    if (rawReleaseDates is! List<Object?>) {
      return null;
    }
    for (final Object? entry in rawReleaseDates) {
      if (entry is! Map<Object?, Object?>) {
        continue;
      }
      final String? certification = _readOptionalString(entry['certification']);
      if (certification != null) {
        return certification;
      }
    }
    return null;
  }

  static List<String> _extractGenreNames(Object? rawGenres) {
    return _extractNamedObjectList(rawGenres);
  }

  static List<String> _extractNamedObjectList(Object? rawObjects) {
    if (rawObjects is! List<Object?>) {
      return const <String>[];
    }
    final List<String> names = <String>[];
    for (final Object? entry in rawObjects) {
      if (entry is Map<Object?, Object?>) {
        final String? name = _readOptionalString(entry['name']);
        if (name != null) {
          names.add(name);
        }
      }
    }
    return names;
  }

  static ({List<SeerrCrewMemberDto> crew, List<SeerrCastMemberDto> cast})
  _extractCredits(Object? rawCredits) {
    if (rawCredits is! Map<Object?, Object?>) {
      return (
        crew: const <SeerrCrewMemberDto>[],
        cast: const <SeerrCastMemberDto>[],
      );
    }

    final List<SeerrCrewMemberDto> parsedCrew = <SeerrCrewMemberDto>[];
    final Object? rawCrew = rawCredits['crew'];
    if (rawCrew is List<Object?>) {
      for (final Object? entry in rawCrew) {
        final SeerrCrewMemberDto? crewMember = SeerrCrewMemberDto.tryFromJson(
          entry,
        );
        if (crewMember != null) {
          parsedCrew.add(crewMember);
        }
      }
    }

    final List<SeerrCastMemberDto> parsedCast = <SeerrCastMemberDto>[];
    final Object? rawCast = rawCredits['cast'];
    if (rawCast is List<Object?>) {
      for (final Object? entry in rawCast) {
        final SeerrCastMemberDto? castMember = SeerrCastMemberDto.tryFromJson(
          entry,
        );
        if (castMember != null) {
          parsedCast.add(castMember);
        }
      }
    }

    return (crew: parsedCrew, cast: parsedCast);
  }

  static List<String> _extractSpokenLanguages(Object? rawSpokenLanguages) {
    if (rawSpokenLanguages is! List<Object?>) {
      return const <String>[];
    }
    final List<String> codes = <String>[];
    for (final Object? entry in rawSpokenLanguages) {
      if (entry is Map<Object?, Object?>) {
        final String? languageCode = _readOptionalString(entry['iso_639_1']);
        if (languageCode != null) {
          codes.add(languageCode.toLowerCase());
        }
      }
    }
    return codes;
  }

  static List<int> _readPositiveIntList(Object? rawList) {
    if (rawList is! List<Object?>) {
      return const <int>[];
    }
    final List<int> parsed = <int>[];
    for (final Object? entry in rawList) {
      if (entry is num && entry > 0) {
        parsed.add(entry.toInt());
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
