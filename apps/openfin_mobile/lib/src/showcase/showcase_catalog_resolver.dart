import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import 'showcase_destination_id.dart';
import 'showcase_episode_item.dart';
import 'showcase_media_item.dart';
import 'showcase_media_status.dart';
import 'showcase_settings_category_id.dart';
import 'showcase_settings_category_item.dart';

/// Resolves localized, offline curated showcase items and Settings categories
/// from [OpenfinMobileLocalizations] while sourcing every artwork tint color
/// from centralized [OpenfinAccentPalettePresets] swatches.
abstract final class ShowcaseCatalogResolver {
  /// Default first Catalogue showcase item ID.
  static const String defaultCatalogueItemId = 'catalogue_eclipse_horizon';

  /// Curated Catalogue showcase item ID pre-seeded as requested in offline
  /// preview mode.
  static const String defaultRequestedCatalogueItemId =
      'catalogue_starfall_protocol';

  /// Default first Movie showcase item ID.
  static const String defaultMovieItemId = 'movie_neon_meridian';

  /// Default first Series showcase item ID.
  static const String defaultSeriesItemId = 'series_chronicle_of_glass';

  /// Returns the default initial item ID for a media [destination].
  static String defaultItemIdForDestination(ShowcaseDestinationId destination) {
    return switch (destination) {
      ShowcaseDestinationId.catalogue => defaultCatalogueItemId,
      ShowcaseDestinationId.movies => defaultMovieItemId,
      ShowcaseDestinationId.series => defaultSeriesItemId,
      ShowcaseDestinationId.settings =>
        ShowcaseSettingsCategoryId.appearance.name,
    };
  }

  /// Resolves the ordered list of curated media entries for [destination].
  static List<ShowcaseMediaItem> resolveMediaItems({
    required OpenfinMobileLocalizations localizations,
    required ShowcaseDestinationId destination,
  }) {
    return switch (destination) {
      ShowcaseDestinationId.catalogue => _buildCatalogueItems(localizations),
      ShowcaseDestinationId.movies => _buildMovieItems(localizations),
      ShowcaseDestinationId.series => _buildSeriesItems(localizations),
      ShowcaseDestinationId.settings => const <ShowcaseMediaItem>[],
    };
  }

  /// Resolves the ordered Settings Master categories.
  static List<ShowcaseSettingsCategoryItem> resolveSettingsCategories(
    OpenfinMobileLocalizations localizations,
  ) {
    return List<ShowcaseSettingsCategoryItem>.unmodifiable(
      <ShowcaseSettingsCategoryItem>[
        ShowcaseSettingsCategoryItem(
          id: ShowcaseSettingsCategoryId.appearance,
          title: localizations.settingsCategoryAppearanceTitle,
          subtitle: localizations.settingsCategoryAppearanceSubtitle,
          icon: Icons.palette_outlined,
        ),
        ShowcaseSettingsCategoryItem(
          id: ShowcaseSettingsCategoryId.glassAndAccessibility,
          title: localizations.settingsCategoryGlassTitle,
          subtitle: localizations.settingsCategoryGlassSubtitle,
          icon: Icons.blur_on_rounded,
        ),
        ShowcaseSettingsCategoryItem(
          id: ShowcaseSettingsCategoryId.aboutAndDiagnostics,
          title: localizations.settingsCategoryDiagnosticsTitle,
          subtitle: localizations.settingsCategoryDiagnosticsSubtitle,
          icon: Icons.info_outline_rounded,
        ),
      ],
    );
  }

  static List<ShowcaseMediaItem> _buildCatalogueItems(
    OpenfinMobileLocalizations localizations,
  ) {
    return List<ShowcaseMediaItem>.unmodifiable(<ShowcaseMediaItem>[
      ShowcaseMediaItem(
        id: defaultCatalogueItemId,
        title: localizations.showcaseCatalogueItem1Title,
        metadataLine: localizations.showcaseCatalogueItem1Meta,
        synopsis: localizations.showcaseCatalogueItem1Synopsis,
        status: ShowcaseMediaStatus.available,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
          localizations.showcaseSpecDolbyAtmos,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.cobaltBlueSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepTealSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.royalVioletSwatch,
        ),
        icon: Icons.auto_awesome_rounded,
      ),
      ShowcaseMediaItem(
        id: defaultRequestedCatalogueItemId,
        title: localizations.showcaseCatalogueItem2Title,
        metadataLine: localizations.showcaseCatalogueItem2Meta,
        synopsis: localizations.showcaseCatalogueItem2Synopsis,
        status: ShowcaseMediaStatus.requested,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.sunsetAmberSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.crimsonRoseSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepWineSwatch,
        ),
        icon: Icons.radar_rounded,
      ),
      ShowcaseMediaItem(
        id: 'catalogue_midnight_archive',
        title: localizations.showcaseCatalogueItem3Title,
        metadataLine: localizations.showcaseCatalogueItem3Meta,
        synopsis: localizations.showcaseCatalogueItem3Synopsis,
        status: ShowcaseMediaStatus.notRequested,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpecFullHd,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.royalVioletSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.magentaPulseSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.cobaltBlueSwatch,
        ),
        icon: Icons.local_movies_outlined,
      ),
    ]);
  }

  static List<ShowcaseMediaItem> _buildMovieItems(
    OpenfinMobileLocalizations localizations,
  ) {
    return List<ShowcaseMediaItem>.unmodifiable(<ShowcaseMediaItem>[
      ShowcaseMediaItem(
        id: defaultMovieItemId,
        title: localizations.showcaseMovieItem1Title,
        metadataLine: localizations.showcaseMovieItem1Meta,
        synopsis: localizations.showcaseMovieItem1Synopsis,
        status: ShowcaseMediaStatus.continueWatching,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
          localizations.showcaseSpecDolbyAtmos,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.rubyCrimsonSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepWineSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.coralEmberSwatch,
        ),
        icon: Icons.movie_creation_outlined,
        watchProgress: 0.64,
      ),
      ShowcaseMediaItem(
        id: 'movie_solaris_echo',
        title: localizations.showcaseMovieItem2Title,
        metadataLine: localizations.showcaseMovieItem2Meta,
        synopsis: localizations.showcaseMovieItem2Synopsis,
        status: ShowcaseMediaStatus.available,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.emeraldSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.oceanCyanSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.sunsetAmberSwatch,
        ),
        icon: Icons.wb_twilight_rounded,
        watchProgress: 0.0,
      ),
      ShowcaseMediaItem(
        id: 'movie_velvet_noir',
        title: localizations.showcaseMovieItem3Title,
        metadataLine: localizations.showcaseMovieItem3Meta,
        synopsis: localizations.showcaseMovieItem3Synopsis,
        status: ShowcaseMediaStatus.watched,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpecFullHd,
          localizations.showcaseSpecDolbyAtmos,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepWineSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.royalVioletSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.crimsonRoseSwatch,
        ),
        icon: Icons.theaters_rounded,
        watchProgress: 1.0,
      ),
    ]);
  }

  static List<ShowcaseMediaItem> _buildSeriesItems(
    OpenfinMobileLocalizations localizations,
  ) {
    return List<ShowcaseMediaItem>.unmodifiable(<ShowcaseMediaItem>[
      ShowcaseMediaItem(
        id: defaultSeriesItemId,
        title: localizations.showcaseSeriesItem1Title,
        metadataLine: localizations.showcaseSeriesItem1Meta,
        synopsis: localizations.showcaseSeriesItem1Synopsis,
        status: ShowcaseMediaStatus.inProgress,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
          localizations.showcaseSpecDolbyAtmos,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.oceanCyanSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepTealSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.cobaltBlueSwatch,
        ),
        icon: Icons.live_tv_rounded,
        watchProgress: 0.42,
        episodes: List<ShowcaseEpisodeItem>.unmodifiable(<ShowcaseEpisodeItem>[
          ShowcaseEpisodeItem(
            id: 'chronicle_s01e01',
            episodeCode: localizations.showcaseSeriesItem1Ep1Code,
            title: localizations.showcaseSeriesItem1Ep1Title,
            durationLabel: localizations.showcaseSeriesItem1Ep1Duration,
            watchProgress: 1.0,
          ),
          ShowcaseEpisodeItem(
            id: 'chronicle_s01e02',
            episodeCode: localizations.showcaseSeriesItem1Ep2Code,
            title: localizations.showcaseSeriesItem1Ep2Title,
            durationLabel: localizations.showcaseSeriesItem1Ep2Duration,
            watchProgress: 0.65,
          ),
          ShowcaseEpisodeItem(
            id: 'chronicle_s01e03',
            episodeCode: localizations.showcaseSeriesItem1Ep3Code,
            title: localizations.showcaseSeriesItem1Ep3Title,
            durationLabel: localizations.showcaseSeriesItem1Ep3Duration,
            watchProgress: 0.0,
          ),
        ]),
      ),
      ShowcaseMediaItem(
        id: 'series_orbital_drift',
        title: localizations.showcaseSeriesItem2Title,
        metadataLine: localizations.showcaseSeriesItem2Meta,
        synopsis: localizations.showcaseSeriesItem2Synopsis,
        status: ShowcaseMediaStatus.continueWatching,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpec4kHdr,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.magentaPulseSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.royalVioletSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.coralEmberSwatch,
        ),
        icon: Icons.rocket_launch_outlined,
        watchProgress: 0.78,
        episodes: List<ShowcaseEpisodeItem>.unmodifiable(<ShowcaseEpisodeItem>[
          ShowcaseEpisodeItem(
            id: 'orbital_s01e01',
            episodeCode: localizations.showcaseSeriesItem2Ep1Code,
            title: localizations.showcaseSeriesItem2Ep1Title,
            durationLabel: localizations.showcaseSeriesItem2Ep1Duration,
            watchProgress: 1.0,
          ),
          ShowcaseEpisodeItem(
            id: 'orbital_s01e02',
            episodeCode: localizations.showcaseSeriesItem2Ep2Code,
            title: localizations.showcaseSeriesItem2Ep2Title,
            durationLabel: localizations.showcaseSeriesItem2Ep2Duration,
            watchProgress: 0.56,
          ),
        ]),
      ),
      ShowcaseMediaItem(
        id: 'series_quiet_signal',
        title: localizations.showcaseSeriesItem3Title,
        metadataLine: localizations.showcaseSeriesItem3Meta,
        synopsis: localizations.showcaseSeriesItem3Synopsis,
        status: ShowcaseMediaStatus.available,
        specBadges: List<String>.unmodifiable(<String>[
          localizations.showcaseSpecFullHd,
        ]),
        primaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.deepTealSwatch,
        ),
        secondaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.emeraldSwatch,
        ),
        tertiaryArtworkColor: const Color(
          OpenfinAccentPalettePresets.oceanCyanSwatch,
        ),
        icon: Icons.waves_rounded,
        watchProgress: 0.0,
        episodes: List<ShowcaseEpisodeItem>.unmodifiable(<ShowcaseEpisodeItem>[
          ShowcaseEpisodeItem(
            id: 'signal_s01e01',
            episodeCode: localizations.showcaseSeriesItem3Ep1Code,
            title: localizations.showcaseSeriesItem3Ep1Title,
            durationLabel: localizations.showcaseSeriesItem3Ep1Duration,
            watchProgress: 0.0,
          ),
          ShowcaseEpisodeItem(
            id: 'signal_s01e02',
            episodeCode: localizations.showcaseSeriesItem3Ep2Code,
            title: localizations.showcaseSeriesItem3Ep2Title,
            durationLabel: localizations.showcaseSeriesItem3Ep2Duration,
            watchProgress: 0.0,
          ),
        ]),
      ),
    ]);
  }
}
