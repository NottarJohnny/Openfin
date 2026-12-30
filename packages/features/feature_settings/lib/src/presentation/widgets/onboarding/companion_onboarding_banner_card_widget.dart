import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur reusable Glass CTA banner launching Phone Companion LAN QR
/// onboarding across Settings → Integrations and unconfigured Jellyfin/Seerr
/// TV setup panels.
///
/// Extracted per Openfin's Rule of Three (`>= 3` mount sites) and non-unique
/// vocation rule with full 10-foot D-Pad focus support.
final class CompanionOnboardingBannerCardWidget extends StatelessWidget {
  /// Creates a [CompanionOnboardingBannerCardWidget].
  const CompanionOnboardingBannerCardWidget({
    required this.onOpenPairingPressed,
    this.autofocusAction = false,
    this.cardKey,
    super.key,
  });

  /// Callback opening [CompanionOnboardingDialogWidget].
  final VoidCallback onOpenPairingPressed;

  /// Requests initial D-Pad focus on the primary CTA button when `true`.
  final bool autofocusAction;

  /// Optional custom key overriding the default banner card key when mounted
  /// simultaneously across multiple visible sections.
  final Key? cardKey;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return GlassCardWidget(
      key:
          cardKey ?? const ValueKey<String>('companion_onboarding_banner_card'),
      tintColor: colorScheme.primary,
      padding: const EdgeInsets.all(OpenfinSpacing.large),
      child: Row(
        children: <Widget>[
          GlassSurfaceWidget(
            enableBlur: false,
            borderRadius: OpenfinRadius.medium,
            tintColor: colorScheme.primary,
            padding: const EdgeInsets.all(OpenfinSpacing.small),
            child: Icon(
              Icons.qr_code_2_rounded,
              size: OpenfinSpacing.extraLarge,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(width: OpenfinSpacing.medium),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  localizations.companionOnboardingBannerTitle,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  localizations.companionOnboardingBannerSubtitle,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: OpenfinSpacing.medium),
          GlassActionButtonWidget(
            key: const ValueKey<String>('companion_onboarding_open_button'),
            label: localizations.companionOnboardingActionLabel,
            icon: Icons.phonelink_setup_rounded,
            autofocus: autofocusAction,
            onPressed: onOpenPairingPressed,
          ),
        ],
      ),
    );
  }
}
