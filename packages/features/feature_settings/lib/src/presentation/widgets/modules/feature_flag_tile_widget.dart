import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/feature_flag_label_resolver.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur Glass preference row displaying a single registered
/// [FeatureFlagState] with its localized title, description, lifecycle/core
/// badge, optional lock hint, and interactive [Switch].
final class FeatureFlagTileWidget extends StatelessWidget {
  /// Creates a [FeatureFlagTileWidget].
  const FeatureFlagTileWidget({
    required this.flagState,
    required this.onToggled,
    super.key,
  });

  /// Resolved runtime state of the feature flag rendered by this tile.
  final FeatureFlagState flagState;

  /// Callback invoked when the user toggles an interactive flag.
  final ValueChanged<bool> onToggled;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final FeatureFlagDefinition definition = flagState.definition;

    final String flagTitle = FeatureFlagLabelResolver.resolveTitle(
      localizations: localizations,
      definition: definition,
    );
    final String flagDescription = FeatureFlagLabelResolver.resolveDescription(
      localizations: localizations,
      definition: definition,
    );
    final String lifecycleBadgeLabel =
        FeatureFlagLabelResolver.resolveLifecycleBadge(
          localizations: localizations,
          lifecycle: definition.lifecycle,
        );
    final bool isInteractive = flagState.canToggle;

    return Semantics(
      toggled: flagState.effectiveEnabled,
      enabled: isInteractive,
      label: flagTitle,
      child: GlassFocusFrameWidget(
        borderRadius: OpenfinRadius.large,
        child: GlassSurfaceWidget(
          key: ValueKey<String>('feature_flag_tile_${definition.id}'),
          level: GlassSurfaceLevel.subtle,
          enableBlur: false,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: OpenfinRadius.large,
              onTap: isInteractive
                  ? () => onToggled(!flagState.effectiveEnabled)
                  : null,
              child: Padding(
                padding: const EdgeInsets.all(OpenfinSpacing.medium),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Wrap(
                                spacing: OpenfinSpacing.extraSmall,
                                runSpacing: OpenfinSpacing.extraExtraSmall,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: <Widget>[
                                  Text(
                                    flagTitle,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                  if (definition.isCoreRequired)
                                    GlassStatusBadgeWidget(
                                      label: localizations.featureFlagBadgeCore,
                                      tone: GlassStatusTone.primary,
                                      icon: Icons.lock_outline_rounded,
                                    )
                                  else
                                    GlassStatusBadgeWidget(
                                      label: lifecycleBadgeLabel,
                                      tone:
                                          definition.lifecycle ==
                                              FeatureFlagLifecycle.experimental
                                          ? GlassStatusTone.warning
                                          : GlassStatusTone.info,
                                    ),
                                ],
                              ),
                              const SizedBox(
                                height: OpenfinSpacing.extraExtraSmall,
                              ),
                              Text(
                                flagDescription,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: OpenfinSpacing.small),
                        // Exclude Switch from D-Pad traversal so the tile
                        // toggles cleanly on a single SELECT/ENTER stop.
                        ExcludeFocus(
                          child: Switch(
                            key: ValueKey<String>(
                              'feature_flag_switch_${definition.id}',
                            ),
                            value: flagState.effectiveEnabled,
                            onChanged: isInteractive ? onToggled : null,
                          ),
                        ),
                      ],
                    ),
                    if (definition.isCoreRequired) ...<Widget>[
                      const SizedBox(height: OpenfinSpacing.extraSmall),
                      Text(
                        localizations.featureFlagCoreLockedHint,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ] else if (flagState
                        .isLockedByParentDependency) ...<Widget>[
                      const SizedBox(height: OpenfinSpacing.extraSmall),
                      Text(
                        localizations.featureFlagDependencyLockedHint,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
