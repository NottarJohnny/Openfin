import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_movie_item_dto.dart';
import '../dtos/jellyfin_movie_user_data_dto.dart';
import 'jellyfin_image_url_builder.dart';

/// Maps raw [JellyfinMovieItemDto] payloads into pure-Dart [JellyfinMovieItem]
/// domain entities, including Jellyfin tick-to-minute conversion and strict
/// `0 < progress < 1` resume fraction derivation.
abstract final class JellyfinMovieItemMapper {
  /// Jellyfin ticks per minute (`10,000,000 ticks/second * 60 seconds`).
  static const int ticksPerMinute = 600000000;

  /// Converts a raw `Items` JSON list from `GET Users/{userId}/Items` into an
  /// unmodifiable list of [JellyfinMovieItem] entities.
  static List<JellyfinMovieItem> toDomainList({
    required List<Object?> rawItems,
    required String canonicalServerUrl,
  }) {
    final List<JellyfinMovieItem> movies = <JellyfinMovieItem>[];
    for (final Object? rawEntry in rawItems) {
      final JellyfinMovieItemDto? dto = JellyfinMovieItemDto.tryFromJson(
        rawEntry,
      );
      if (dto == null) {
        continue;
      }
      movies.add(toDomain(dto: dto, canonicalServerUrl: canonicalServerUrl));
    }
    return List<JellyfinMovieItem>.unmodifiable(movies);
  }

  /// Converts a single [JellyfinMovieItemDto] into a [JellyfinMovieItem].
  static JellyfinMovieItem toDomain({
    required JellyfinMovieItemDto dto,
    required String canonicalServerUrl,
  }) {
    final int? runtimeMinutes = _resolveRuntimeMinutes(dto.runTimeTicks);
    final double? playbackProgressFraction = _resolvePlaybackProgressFraction(
      userData: dto.userData,
      runTimeTicks: dto.runTimeTicks,
    );
    final String? posterUrl = JellyfinImageUrlBuilder.buildPrimaryPosterUrl(
      canonicalServerUrl: canonicalServerUrl,
      itemId: dto.id,
      primaryImageTag: dto.primaryImageTag,
    );

    return JellyfinMovieItem(
      id: dto.id,
      title: dto.name,
      releaseYear: dto.productionYear,
      runtimeMinutes: runtimeMinutes,
      communityRating: dto.communityRating,
      overview: dto.overview,
      genres: dto.genres,
      posterUrl: posterUrl,
      isPlayed: dto.userData.isPlayed,
      isFavorite: dto.userData.isFavorite,
      playbackProgressFraction: playbackProgressFraction,
    );
  }

  /// Converts Jellyfin `RunTimeTicks` into whole minutes. Returns `null` when
  /// missing or non-positive so UI badges omit bogus `0m` durations.
  static int? _resolveRuntimeMinutes(int? runTimeTicks) {
    if (runTimeTicks == null || runTimeTicks <= 0) {
      return null;
    }
    final int roundedMinutes = (runTimeTicks / ticksPerMinute).round();
    return roundedMinutes > 0 ? roundedMinutes : 1;
  }

  /// Derives a normalized resume progress fraction strictly within `(0.0, 1.0)`.
  ///
  /// ### Invariants
  /// - When `userData.isPlayed == true`, always returns `null` so completed
  ///   movies show the `Watched` badge without a redundant resume progress bar.
  /// - Prefers Jellyfin's `UserData.PlayedPercentage` (`0..100`) when present;
  ///   falls back to `PlaybackPositionTicks / RunTimeTicks` when servers omit
  ///   `PlayedPercentage` on older Jellyfin builds.
  /// - Any value `<= 0.0` or `>= 1.0` returns `null`.
  static double? _resolvePlaybackProgressFraction({
    required JellyfinMovieUserDataDto userData,
    required int? runTimeTicks,
  }) {
    if (userData.isPlayed) {
      return null;
    }

    double? candidateFraction;
    if (userData.playedPercentage != null) {
      candidateFraction = userData.playedPercentage! / 100.0;
    } else if (userData.playbackPositionTicks != null &&
        userData.playbackPositionTicks! > 0 &&
        runTimeTicks != null &&
        runTimeTicks > 0) {
      candidateFraction = userData.playbackPositionTicks! / runTimeTicks;
    }

    if (candidateFraction == null ||
        !candidateFraction.isFinite ||
        candidateFraction <= 0.0 ||
        candidateFraction >= 1.0) {
      return null;
    }

    return candidateFraction;
  }
}
