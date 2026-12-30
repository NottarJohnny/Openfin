import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Adaptive zero-blur content panel inside `CompanionOnboardingDialogWidget`
/// displaying the scannable high-contrast QR code, readable fallback LAN URL,
/// 5-minute countdown badge, LAN privacy notice, and Wi-Fi troubleshooting
/// hint.
final class CompanionQrPairingContentWidget extends StatelessWidget {
  /// Creates a [CompanionQrPairingContentWidget].
  const CompanionQrPairingContentWidget({
    required this.session,
    required this.remainingSeconds,
    super.key,
  });

  /// Slightly larger QR square (`232dp`) tailored for 10-foot living-room TV
  /// camera scanning distances.
  static const double _tvQrDimension = 232.0;

  /// Compact QR square (`204dp`) tailored for handheld/tablet modal dialogs.
  static const double _touchQrDimension = 204.0;

  /// Threshold (`60 s`) below which the countdown pill switches to warning tone.
  static const int _warningCountdownThresholdSeconds = 60;

  /// Active ephemeral LAN pairing session metadata.
  final CompanionOnboardingSession session;

  /// Remaining pairing TTL in seconds.
  final int remainingSeconds;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isWideLayout =
        context.isTvFormFactor || context.isOpenfinSplitLayout;
    final String formattedTime = _formatCountdown(remainingSeconds);
    final GlassStatusTone countdownTone =
        remainingSeconds <= _warningCountdownThresholdSeconds
        ? GlassStatusTone.warning
        : GlassStatusTone.info;

    final Widget qrCard = GlassQrCodeCardWidget(
      key: const ValueKey<String>('companion_onboarding_qr_card'),
      data: session.pairingUrl,
      size: isWideLayout ? _tvQrDimension : _touchQrDimension,
      semanticsLabel: localizations.companionOnboardingQrSemanticsLabel,
    );

    final Widget detailsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassStatusBadgeWidget(
          key: const ValueKey<String>('companion_onboarding_countdown_badge'),
          label: localizations.companionOnboardingCountdownLabel(formattedTime),
          tone: countdownTone,
          icon: Icons.timer_outlined,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        Text(
          localizations.companionOnboardingScanInstructions,
          style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassSurfaceWidget(
          enableBlur: false,
          borderRadius: OpenfinRadius.medium,
          padding: const EdgeInsets.all(OpenfinSpacing.small),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                localizations.companionOnboardingFallbackUrlLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.extraExtraSmall),
              SelectableText(
                session.pairingUrl,
                key: const ValueKey<String>(
                  'companion_onboarding_fallback_url',
                ),
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassCompactNoticeStripWidget(
          key: const ValueKey<String>('companion_onboarding_privacy_notice'),
          icon: Icons.shield_outlined,
          message: localizations.companionOnboardingPrivacyNotice,
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Text(
          localizations.companionOnboardingLanHint,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );

    if (isWideLayout) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          qrCard,
          const SizedBox(width: OpenfinSpacing.large),
          Expanded(child: detailsColumn),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(child: qrCard),
        const SizedBox(height: OpenfinSpacing.medium),
        detailsColumn,
      ],
    );
  }

  static String _formatCountdown(int totalSeconds) {
    final int clampedSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final int minutes = clampedSeconds ~/ 60;
    final int seconds = clampedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
