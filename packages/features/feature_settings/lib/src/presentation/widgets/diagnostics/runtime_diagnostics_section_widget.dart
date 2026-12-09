import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import 'bootstrap_greeting_card_widget.dart';

/// Toggleable Level-2 UI section (`section.settings.diagnostics`) rendering
/// Openfin's `openfin_core` greeting, active locale status, viewport
/// [OpenfinBreakpoint], and Liquid Glass / Reduced Transparency mode badges
/// inside the `settings.diagnostics` slot.
final class RuntimeDiagnosticsSectionWidget extends StatelessWidget {
  /// Creates a [RuntimeDiagnosticsSectionWidget].
  const RuntimeDiagnosticsSectionWidget({
    required this.requestedLocaleTag,
    super.key,
  });

  /// Originally requested OS or overridden locale tag evaluated by
  /// `openfin_core`.
  final String requestedLocaleTag;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final OpenfinBreakpoint activeBreakpoint = context.openfinBreakpoint;
    final bool isOsHighContrastActive = context.isOsHighContrastActive;
    final bool isUserReducedTransparency =
        context.openfinGlassTheme.isReducedTransparencyEnabled;

    final String breakpointLabel = switch (activeBreakpoint) {
      OpenfinBreakpoint.compact => localizations.diagnosticsBreakpointCompact,
      OpenfinBreakpoint.medium => localizations.diagnosticsBreakpointMedium,
      OpenfinBreakpoint.expanded => localizations.diagnosticsBreakpointExpanded,
    };
    final String transparencyModeLabel = isOsHighContrastActive
        ? localizations.diagnosticsTransparencyReducedOs
        : isUserReducedTransparency
        ? localizations.diagnosticsTransparencyReducedUser
        : localizations.diagnosticsTransparencyLiquidGlass;

    return Column(
      key: const ValueKey<String>('runtime_diagnostics_section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        BootstrapGreetingCardWidget(requestedLocaleTag: requestedLocaleTag),
        const SizedBox(height: OpenfinSpacing.large),
        GlassSectionHeaderWidget(
          title: localizations.diagnosticsRuntimeSectionTitle,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        Wrap(
          spacing: OpenfinSpacing.extraSmall,
          runSpacing: OpenfinSpacing.extraSmall,
          children: <Widget>[
            GlassStatusBadgeWidget(
              label: localizations.diagnosticsBreakpointLabel(breakpointLabel),
              tone: GlassStatusTone.info,
              icon: Icons.devices_rounded,
            ),
            GlassStatusBadgeWidget(
              label: transparencyModeLabel,
              tone: (isOsHighContrastActive || isUserReducedTransparency)
                  ? GlassStatusTone.warning
                  : GlassStatusTone.positive,
              icon: Icons.blur_on_rounded,
            ),
          ],
        ),
      ],
    );
  }
}
