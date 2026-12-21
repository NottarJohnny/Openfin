import 'package:openfin_core/openfin_core.dart';

import '../dtos/seerr_catalogue_item_dto.dart';

/// Maps [SeerrCatalogueItemDto] payloads into immutable [SeerrCatalogueItem]
/// domain entities, normalizing TMDB image URLs, filtering out `person`
/// entries, and translating Seerr `mediaInfo.status` codes.
abstract final class SeerrCatalogueItemMapper {
  /// Base TMDB HTTPS URL for `w500` 2:3 poster artwork.
  static const String tmdbPosterBaseUrl = 'https://image.tmdb.org/t/p/w500';

  /// Base TMDB HTTPS URL for `w780` 16:9 backdrop artwork.
  static const String tmdbBackdropBaseUrl = 'https://image.tmdb.org/t/p/w780';

  /// Base TMDB HTTPS URL for `w185` 2:3 cast portrait artwork.
  static const String tmdbProfileBaseUrl = 'https://image.tmdb.org/t/p/w185';

  /// Seerr `mediaInfo.status` integer code for pending approval.
  static const int _seerrStatusPending = 2;

  /// Seerr `mediaInfo.status` integer code for approved / processing.
  static const int _seerrStatusProcessing = 3;

  /// Seerr `mediaInfo.status` integer code for partially available media.
  static const int _seerrStatusPartiallyAvailable = 4;

  /// Seerr `mediaInfo.status` integer code for fully available media.
  static const int _seerrStatusAvailable = 5;

  /// Maps a single [dto] into a [SeerrCatalogueItem], returning `null` when
  /// the item represents a non-media entry (such as `person`) or lacks a
  /// displayable title.
  static SeerrCatalogueItem? tryToDomain(
    SeerrCatalogueItemDto dto, {
    SeerrMediaType? fallbackMediaType,
    String? canonicalServerUrl,
  }) {
    final SeerrMediaType? resolvedMediaType = _resolveMediaType(
      rawMediaType: dto.mediaType,
      fallbackMediaType: fallbackMediaType,
    );
    if (resolvedMediaType == null) {
      return null;
    }

    final String? resolvedTitle = resolvedMediaType == SeerrMediaType.movie
        ? (dto.title ?? dto.name)
        : (dto.name ?? dto.title);
    if (resolvedTitle == null || resolvedTitle.trim().isEmpty) {
      return null;
    }

    final String? rawReleaseDate = resolvedMediaType == SeerrMediaType.movie
        ? (dto.releaseDate ?? dto.firstAirDate)
        : (dto.firstAirDate ?? dto.releaseDate);

    return SeerrCatalogueItem(
      tmdbId: dto.id,
      mediaType: resolvedMediaType,
      title: resolvedTitle.trim(),
      overview: dto.overview,
      posterUrl: resolveArtworkUrl(
        rawPath: dto.posterPath,
        tmdbBaseUrl: tmdbPosterBaseUrl,
        canonicalServerUrl: canonicalServerUrl,
      ),
      backdropUrl: resolveArtworkUrl(
        rawPath: dto.backdropPath,
        tmdbBaseUrl: tmdbBackdropBaseUrl,
        canonicalServerUrl: canonicalServerUrl,
      ),
      voteAverage: dto.voteAverage,
      voteCount: dto.voteCount,
      releaseDate: rawReleaseDate,
      releaseYear: _parseReleaseYear(rawReleaseDate),
      genreIds: dto.genreIds,
      originalLanguage: dto.originalLanguage,
      availabilityStatus: mapAvailabilityStatus(dto.mediaInfoStatus),
    );
  }

  /// Maps a list of raw [dtos], dropping unsupported `person` entries and
  /// optionally restricting results to [requiredMediaType].
  static List<SeerrCatalogueItem> toDomainList(
    Iterable<SeerrCatalogueItemDto> dtos, {
    SeerrMediaType? fallbackMediaType,
    SeerrMediaType? requiredMediaType,
    String? canonicalServerUrl,
  }) {
    final List<SeerrCatalogueItem> mappedItems = <SeerrCatalogueItem>[];
    for (final SeerrCatalogueItemDto dto in dtos) {
      final SeerrCatalogueItem? item = tryToDomain(
        dto,
        fallbackMediaType: fallbackMediaType,
        canonicalServerUrl: canonicalServerUrl,
      );
      if (item == null) {
        continue;
      }
      if (requiredMediaType != null && item.mediaType != requiredMediaType) {
        continue;
      }
      mappedItems.add(item);
    }
    return List<SeerrCatalogueItem>.unmodifiable(mappedItems);
  }

  /// Translates a Seerr `mediaInfo.status` integer into
  /// [SeerrMediaAvailabilityStatus].
  static SeerrMediaAvailabilityStatus mapAvailabilityStatus(int? statusCode) {
    return switch (statusCode) {
      _seerrStatusPending => SeerrMediaAvailabilityStatus.pending,
      _seerrStatusProcessing => SeerrMediaAvailabilityStatus.requested,
      _seerrStatusPartiallyAvailable =>
        SeerrMediaAvailabilityStatus.partiallyAvailable,
      _seerrStatusAvailable => SeerrMediaAvailabilityStatus.available,
      _ => SeerrMediaAvailabilityStatus.unknown,
    };
  }

  static SeerrMediaType? _resolveMediaType({
    required String? rawMediaType,
    required SeerrMediaType? fallbackMediaType,
  }) {
    final String? normalized = rawMediaType?.trim().toLowerCase();
    return switch (normalized) {
      'movie' => SeerrMediaType.movie,
      'tv' => SeerrMediaType.tv,
      // Explicitly drop actor/director `person` entries returned by Seerr
      // multi-search and trending endpoints.
      'person' => null,
      null || '' => fallbackMediaType,
      _ => null,
    };
  }

  /// Resolves a Seerr poster, backdrop, episode still, or avatar path into a
  /// concrete URL, routing self-hosted Seerr `/imageproxy/...` and
  /// `/avatarproxy/...` paths through [canonicalServerUrl] (including verified
  /// `127.0.0.1` loopback capability-bridge wire URLs in VPN mode) while
  /// keeping standard `/path.jpg` references on the TMDB HTTPS CDN.
  static String? resolveArtworkUrl({
    required String? rawPath,
    required String tmdbBaseUrl,
    String? canonicalServerUrl,
  }) {
    if (rawPath == null) {
      return null;
    }
    final String trimmed = rawPath.trim();
    if (trimmed.isEmpty || trimmed.startsWith('//')) {
      return null;
    }
    if (trimmed.startsWith('https://') ||
        OpenfinServerUrlValidator.isVerifiedLoopbackBridgeUrl(trimmed)) {
      return trimmed;
    }

    final String lowerTrimmed = trimmed.toLowerCase();
    final bool isSelfHostedSeerrProxyPath =
        lowerTrimmed.startsWith('/imageproxy/') ||
        lowerTrimmed.startsWith('/avatarproxy/') ||
        lowerTrimmed.startsWith('imageproxy/') ||
        lowerTrimmed.startsWith('avatarproxy/');
    if (isSelfHostedSeerrProxyPath) {
      if (canonicalServerUrl == null) {
        return null;
      }
      final String? verifiedWireBase =
          OpenfinServerUrlValidator.tryNormalizeWireBaseUrl(canonicalServerUrl);
      if (verifiedWireBase == null) {
        return null;
      }
      final String relativeProxyPath = trimmed.startsWith('/')
          ? trimmed.substring(1)
          : trimmed;
      if (relativeProxyPath.startsWith('/')) {
        return null;
      }
      return Uri.parse(
        '$verifiedWireBase/',
      ).resolve(relativeProxyPath).toString();
    }

    if (trimmed.startsWith('/')) {
      return '$tmdbBaseUrl$trimmed';
    }
    return null;
  }

  static int? _parseReleaseYear(String? rawDate) {
    if (rawDate == null || rawDate.length < 4) {
      return null;
    }
    return int.tryParse(rawDate.substring(0, 4));
  }
}
