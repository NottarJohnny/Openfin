import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Pure presentation factory building deterministic, offline-safe, localized
/// sample [MediaCarouselItemData] items for `MediaCarouselLivePreviewWidget`.
///
/// Uses only active [ColorScheme] and [OpenfinGlassThemeExtension] tokens (zero
/// hardcoded colors or copy) so the live preview adapts cleanly to Dark Cinema,
/// Light Pearlescent, custom 3-role accent palettes, and EN/FR locale switches.
abstract final class MediaCarouselPreviewSampleFactory {
  /// Stable sample item identifiers reused across both `2:3` and `16:9`
  /// variants to guarantee functional and callback parity.
  static const String sampleOneId = 'preview_sample_solaris_horizon';
  static const String sampleTwoId = 'preview_sample_midnight_harbour';
  static const String sampleThreeId = 'preview_sample_glass_observatory';
  static const String sampleFourId = 'preview_sample_velvet_orbit';

  /// Builds the ordered list of four deterministic localized preview items.
  static List<MediaCarouselItemData> buildSampleItems({
    required FeatureSettingsLocalizations localizations,
    required ColorScheme colorScheme,
    required OpenfinGlassThemeExtension glassTheme,
  }) {
    return <MediaCarouselItemData>[
      MediaCarouselItemData(
        id: sampleOneId,
        title: localizations.componentPreviewSampleOneTitle,
        subtitle: localizations.componentPreviewSampleOneSubtitle,
        badgeLabel: localizations.componentPreviewSampleOneBadge,
        badgeTone: GlassStatusTone.positive,
        fallbackAccentColor: colorScheme.primary,
        fallbackIcon: Icons.rocket_launch_outlined,
      ),
      MediaCarouselItemData(
        id: sampleTwoId,
        title: localizations.componentPreviewSampleTwoTitle,
        subtitle: localizations.componentPreviewSampleTwoSubtitle,
        badgeLabel: localizations.componentPreviewSampleTwoBadge,
        badgeTone: GlassStatusTone.info,
        fallbackAccentColor: colorScheme.secondary,
        fallbackIcon: Icons.local_movies_outlined,
      ),
      MediaCarouselItemData(
        id: sampleThreeId,
        title: localizations.componentPreviewSampleThreeTitle,
        subtitle: localizations.componentPreviewSampleThreeSubtitle,
        badgeLabel: localizations.componentPreviewSampleThreeBadge,
        badgeTone: GlassStatusTone.warning,
        fallbackAccentColor: colorScheme.tertiary,
        fallbackIcon: Icons.auto_awesome_outlined,
      ),
      MediaCarouselItemData(
        id: sampleFourId,
        title: localizations.componentPreviewSampleFourTitle,
        subtitle: localizations.componentPreviewSampleFourSubtitle,
        badgeLabel: localizations.componentPreviewSampleFourBadge,
        badgeTone: GlassStatusTone.primary,
        fallbackAccentColor: glassTheme.infoColor,
        fallbackIcon: Icons.movie_creation_outlined,
      ),
    ];
  }
}
