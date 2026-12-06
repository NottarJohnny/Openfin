import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_radius.dart';
import '../../theme/openfin_mobile_spacing.dart';

/// Displays live preview badges for Openfin's three configurable semantic
/// accent roles (**Primary**, **Secondary**, **Tertiary**) with WCAG AA
/// foreground contrast text and formatted `#RRGGBB` hex labels.
final class AccentRolePreviewRowWidget extends StatelessWidget {
  /// Creates an [AccentRolePreviewRowWidget].
  const AccentRolePreviewRowWidget({required this.accentPalette, super.key});

  /// Active 3-role accent palette rendered as live preview badges.
  final OpenfinAccentPalette accentPalette;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);

    final List<
      ({OpenfinAccentRole role, Color backgroundColor, Color foregroundColor})
    >
    roleBadges =
        <
          ({
            OpenfinAccentRole role,
            Color backgroundColor,
            Color foregroundColor,
          })
        >[
          (
            role: OpenfinAccentRole.primary,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
          (
            role: OpenfinAccentRole.secondary,
            backgroundColor: colorScheme.secondary,
            foregroundColor: colorScheme.onSecondary,
          ),
          (
            role: OpenfinAccentRole.tertiary,
            backgroundColor: colorScheme.tertiary,
            foregroundColor: colorScheme.onTertiary,
          ),
        ];

    return Wrap(
      spacing: OpenfinMobileSpacing.small,
      runSpacing: OpenfinMobileSpacing.small,
      children: roleBadges.map((roleBadgeConfiguration) {
        final String roleLabel = AccentPresetLabelResolver.resolveRoleLabel(
          localizations: localizations,
          role: roleBadgeConfiguration.role,
        );
        final String formattedHex = OpenfinColorValidator.formatHexRgb(
          accentPalette.colorValueForRole(roleBadgeConfiguration.role),
        );

        return DecoratedBox(
          decoration: BoxDecoration(
            color: roleBadgeConfiguration.backgroundColor,
            borderRadius: OpenfinMobileRadius.pill,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OpenfinMobileSpacing.medium,
              vertical: OpenfinMobileSpacing.small,
            ),
            child: Text(
              '$roleLabel · $formattedHex',
              style: themeData.textTheme.labelMedium?.copyWith(
                color: roleBadgeConfiguration.foregroundColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
