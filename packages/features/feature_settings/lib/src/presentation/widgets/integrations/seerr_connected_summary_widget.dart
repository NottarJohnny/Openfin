import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur summary widget displaying active or offline Seerr connection
/// metadata alongside **Test Connection / Retry** and **Disconnect** actions.
final class SeerrConnectedSummaryWidget extends StatelessWidget {
  /// Creates a [SeerrConnectedSummaryWidget].
  const SeerrConnectedSummaryWidget({
    required this.credentials,
    required this.status,
    required this.isActionInFlight,
    required this.onTestConnectionPressed,
    required this.onDisconnectConfirmed,
    this.serverStatus,
    this.userProfile,
    super.key,
  });

  /// Active or persisted Seerr session credentials metadata.
  final SeerrSessionCredentials credentials;

  /// Current Seerr connection status (`connected`, `offline`, or `connecting`).
  final SeerrConnectionStatus status;

  /// Disables actions while a check or disconnect is in flight.
  final bool isActionInFlight;

  /// Optional reported server status metadata (version).
  final SeerrServerStatus? serverStatus;

  /// Optional verified Seerr user profile.
  final SeerrUserProfile? userProfile;

  /// Callback triggering an on-demand connection and session health check.
  final VoidCallback onTestConnectionPressed;

  /// Callback invoked only after the user confirms the disconnect dialog.
  final VoidCallback onDisconnectConfirmed;

  Future<void> _confirmDisconnect(BuildContext context) async {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool isConfirmed = await GlassConfirmationDialogWidget.show(
      context: context,
      icon: Icons.logout_rounded,
      title: localizations.seerrDisconnectDialogTitle,
      message: localizations.seerrDisconnectDialogMessage,
      confirmLabel: localizations.seerrDisconnectDialogConfirm,
      cancelLabel: localizations.seerrDisconnectDialogCancel,
    );
    if (isConfirmed) {
      onDisconnectConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final String resolvedUsername =
        userProfile?.username ?? credentials.username;
    final String authModeLabel = credentials.authMode == SeerrAuthMode.jellyfin
        ? localizations.seerrAuthModeJellyfin
        : localizations.seerrAuthModeLocal;
    final String primaryActionLabel = status == SeerrConnectionStatus.offline
        ? localizations.seerrRetryConnectionButton
        : localizations.seerrTestConnectionButton;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassKeyValueRowWidget(
          icon: Icons.language_rounded,
          label: localizations.seerrSummaryServerLabel,
          value: credentials.serverUrl,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.person_outline_rounded,
          label: localizations.seerrSummaryUserLabel,
          value: resolvedUsername,
        ),
        GlassKeyValueRowWidget(
          icon: Icons.verified_user_outlined,
          label: localizations.seerrSummaryAuthModeLabel,
          value: authModeLabel,
        ),
        if (serverStatus != null)
          GlassKeyValueRowWidget(
            icon: Icons.tag_rounded,
            label: localizations.seerrSummaryVersionLabel,
            value: serverStatus!.version,
          ),
        const SizedBox(height: OpenfinSpacing.medium),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('seerr_test_connection_button'),
              label: isActionInFlight
                  ? localizations.seerrConnectingButton
                  : primaryActionLabel,
              icon: Icons.refresh_rounded,
              onPressed: isActionInFlight ? null : onTestConnectionPressed,
            ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('seerr_disconnect_button'),
              label: localizations.seerrDisconnectButton,
              icon: Icons.logout_rounded,
              variant: GlassButtonVariant.secondary,
              onPressed: isActionInFlight
                  ? null
                  : () => _confirmDisconnect(context),
            ),
          ],
        ),
      ],
    );
  }
}
