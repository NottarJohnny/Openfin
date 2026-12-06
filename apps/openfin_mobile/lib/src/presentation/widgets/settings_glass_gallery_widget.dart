import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';

/// Interactive Liquid Glass gallery displaying all four [GlassSurfaceLevel]
/// tiers (`Subtle`, `Regular`, `Elevated`, `Dock`) alongside representative
/// atomic components.
///
/// Every nested tier preview explicitly sets `enableBlur: false` because this
/// gallery sits inside an already-blurred `GlassSurfaceLevel.regular` Detail
/// pane, strictly respecting Openfin's `<= 2` active `BackdropFilter` budget.
final class SettingsGlassGalleryWidget extends StatelessWidget {
  /// Creates a [SettingsGlassGalleryWidget].
  const SettingsGlassGalleryWidget({super.key});

  /// Sample watch-progress fraction shown on the gallery progress bar preview.
  static const double _sampleProgressFraction = 0.68;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.glassGallerySectionTitle,
          subtitle: localizations.glassGallerySectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        _buildTierPreviewCard(
          context: context,
          level: GlassSurfaceLevel.subtle,
          title: localizations.glassTierSubtleTitle,
          description: localizations.glassTierSubtleDescription,
          badgeLabel: localizations.glassTierSubtleBadge,
          tone: GlassStatusTone.neutral,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        _buildTierPreviewCard(
          context: context,
          level: GlassSurfaceLevel.regular,
          title: localizations.glassTierRegularTitle,
          description: localizations.glassTierRegularDescription,
          badgeLabel: localizations.glassTierRegularBadge,
          tone: GlassStatusTone.info,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        _buildTierPreviewCard(
          context: context,
          level: GlassSurfaceLevel.elevated,
          title: localizations.glassTierElevatedTitle,
          description: localizations.glassTierElevatedDescription,
          badgeLabel: localizations.glassTierElevatedBadge,
          tone: GlassStatusTone.secondary,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        _buildTierPreviewCard(
          context: context,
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
                semanticsLabel: localizations.showcaseWatchProgressLabel(
                  (_sampleProgressFraction * 100).round(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTierPreviewCard({
    required BuildContext context,
    required GlassSurfaceLevel level,
    required String title,
    required String description,
    required String badgeLabel,
    required GlassStatusTone tone,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return GlassSurfaceWidget(
      level: level,
      // Explicitly disable nested blur so the Detail pane (`Layer 1`) +
      // Floating Glass Dock (`Layer 2`) stay strictly within `<= 2` layers.
      enableBlur: false,
      borderRadius: level == GlassSurfaceLevel.dock
          ? OpenfinRadius.dock
          : OpenfinRadius.large,
      padding: const EdgeInsets.all(OpenfinSpacing.medium),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: OpenfinSpacing.extraSmall),
          GlassStatusBadgeWidget(label: badgeLabel, tone: tone),
        ],
      ),
    );
  }
}
