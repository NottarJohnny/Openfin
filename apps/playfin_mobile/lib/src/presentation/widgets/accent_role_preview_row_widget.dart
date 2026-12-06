import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/accent_preset_label_resolver.dart';
import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../theme/playfin_mobile_radius.dart';
import '../../theme/playfin_mobile_spacing.dart';

/// Displays live preview badges for Playfin's three configurable semantic
/// accent roles (**Primary**, **Secondary**, **Tertiary**) with WCAG AA
/// foreground contrast text and formatted `#RRGGBB` hex labels.
final class AccentRolePreviewRowWidget extends StatelessWidget {
  /// Creates an [AccentRolePreviewRowWidget].
  const AccentRolePreviewRowWidget({required this.accentPalette, super.key});

  /// Active 3-role accent palette rendered as live preview badges.
  final PlayfinAccentPalette accentPalette;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final ColorScheme colorScheme = themeData.colorScheme;
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);

    final List<
      ({PlayfinAccentRole role, Color backgroundColor, Color foregroundColor})
    >
    roleBadges =
        <
          ({
            PlayfinAccentRole role,
            Color backgroundColor,
            Color foregroundColor,
          })
        >[
          (
            role: PlayfinAccentRole.primary,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
          (
            role: PlayfinAccentRole.secondary,
            backgroundColor: colorScheme.secondary,
            foregroundColor: colorScheme.onSecondary,
          ),
          (
            role: PlayfinAccentRole.tertiary,
            backgroundColor: colorScheme.tertiary,
            foregroundColor: colorScheme.onTertiary,
          ),
        ];

    return Wrap(
      spacing: PlayfinMobileSpacing.small,
      runSpacing: PlayfinMobileSpacing.small,
      children: roleBadges.map((roleBadgeConfiguration) {
        final String roleLabel = AccentPresetLabelResolver.resolveRoleLabel(
          localizations: localizations,
          role: roleBadgeConfiguration.role,
        );
        final String formattedHex = PlayfinColorValidator.formatHexRgb(
          accentPalette.colorValueForRole(roleBadgeConfiguration.role),
        );

        return DecoratedBox(
          decoration: BoxDecoration(
            color: roleBadgeConfiguration.backgroundColor,
            borderRadius: PlayfinMobileRadius.pill,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: PlayfinMobileSpacing.medium,
              vertical: PlayfinMobileSpacing.small,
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
