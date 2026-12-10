import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Multi-select Glass chip selector for choosing TV seasons inside
/// [SeerrRequestMediaDialogWidget].
///
/// Renders a localized section heading matching [GlassFilterChipSelectorWidget]
/// followed by a wrapped group of toggleable [GlassChipWidget] items for each
/// season in [seasons].
final class SeerrRequestSeasonSelectorWidget extends StatelessWidget {
  /// Creates a [SeerrRequestSeasonSelectorWidget].
  const SeerrRequestSeasonSelectorWidget({
    required this.seasons,
    required this.selectedSeasons,
    required this.onToggleSeason,
    super.key,
  });

  /// Ordered list of selectable TV seasons (`Specials` placed last).
  final List<SeerrSeasonSummary> seasons;

  /// Currently selected season numbers.
  final Set<int> selectedSeasons;

  /// Callback invoked with the tapped season number to toggle its selection.
  final ValueChanged<int> onToggleSeason;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          localizations.catalogueDetailRequestSeasonsLabel,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            for (final SeerrSeasonSummary season in seasons)
              GlassChipWidget(
                label: season.isSpecials
                    ? localizations.catalogueDetailSpecialsLabel
                    : localizations.catalogueDetailSeasonLabel(
                        season.seasonNumber,
                      ),
                isSelected: selectedSeasons.contains(season.seasonNumber),
                onSelected: () => onToggleSeason(season.seasonNumber),
              ),
          ],
        ),
      ],
    );
  }
}
