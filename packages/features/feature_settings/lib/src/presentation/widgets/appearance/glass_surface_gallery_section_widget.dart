import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import 'glass_tier_preview_card_widget.dart';

/// Opt-in experimental Level-2 UI section (`section.settings.glass_gallery`)
/// displaying all four [GlassSurfaceLevel] tiers and representative atomic
/// Glass components inside the `settings.appearance` slot.
final class GlassSurfaceGallerySectionWidget extends StatelessWidget {
  /// Creates a [GlassSurfaceGallerySectionWidget].
  const GlassSurfaceGallerySectionWidget({super.key});

  /// Sample watch-progress fraction shown on the gallery progress bar preview.
  static const double _sampleProgressFraction = 0.68;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    return Column(
      key: const ValueKey<String>('glass_surface_gallery_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.glassGallerySectionTitle,
          subtitle: localizations.glassGallerySectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTierPreviewCardWidget(
          level: GlassSurfaceLevel.subtle,
          title: localizations.glassTierSubtleTitle,
          description: localizations.glassTierSubtleDescription,
          badgeLabel: localizations.glassTierSubtleBadge,
          tone: GlassStatusTone.neutral,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassTierPreviewCardWidget(
          level: GlassSurfaceLevel.regular,
          title: localizations.glassTierRegularTitle,
          description: localizations.glassTierRegularDescription,
          badgeLabel: localizations.glassTierRegularBadge,
          tone: GlassStatusTone.info,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassTierPreviewCardWidget(
          level: GlassSurfaceLevel.elevated,
          title: localizations.glassTierElevatedTitle,
          description: localizations.glassTierElevatedDescription,
          badgeLabel: localizations.glassTierElevatedBadge,
          tone: GlassStatusTone.secondary,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassTierPreviewCardWidget(
          level: GlassSurfaceLevel.dock,
          title: localizations.glassTierDockTitle,
          description: localizations.glassTierDockDescription,
          badgeLabel: localizations.glassTierDockBadge,
          tone: GlassStatusTone.primary,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassSurfaceWidget(
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          padding: const EdgeInsets.all(OpenfinSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: OpenfinSpacing.extraSmall,
                runSpacing: OpenfinSpacing.extraSmall,
                children: <Widget>[
                  GlassActionButtonWidget(
                    label: localizations.glassGallerySamplePrimaryButton,
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {},
                  ),
                  GlassActionButtonWidget(
                    label: localizations.glassGallerySampleSecondaryButton,
                    variant: GlassButtonVariant.secondary,
                    onPressed: () {},
                  ),
                  GlassChipWidget(
                    label: localizations.glassGallerySampleChipLabel,
                    isSelected: true,
                    onSelected: () {},
                  ),
                ],
              ),
              const SizedBox(height: OpenfinSpacing.medium),
              GlassProgressBarWidget(
                progress: _sampleProgressFraction,
                semanticsLabel: localizations.glassGallerySampleProgressLabel(
                  (_sampleProgressFraction * 100).round(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
