import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../state/jellyfin_quick_connect_phase.dart';
import '../../state/jellyfin_quick_connect_view_state.dart';

/// Zero-blur footer action bar for `JellyfinQuickConnectDialogWidget` adapting
/// primary D-Pad focus across active polling, code expiry, disabled server,
/// fail-closed VPN gate, and generic error states.
final class JellyfinQuickConnectDialogFooterWidget extends StatelessWidget {
  /// Creates a [JellyfinQuickConnectDialogFooterWidget].
  const JellyfinQuickConnectDialogFooterWidget({
    required this.quickConnectState,
    required this.canOpenNetworkSettings,
    required this.onRetryOrRegenerate,
    required this.onUsePasswordFallback,
    required this.onOpenNetworkSettings,
    required this.onCancel,
    super.key,
  });

  /// Current Jellyfin Quick Connect presentation state.
  final JellyfinQuickConnectViewState quickConnectState;

  /// Whether a navigation callback to **Network & VPN** was supplied.
  final bool canOpenNetworkSettings;

  /// Invoked when regenerating an expired code or retrying initiation.
  final VoidCallback onRetryOrRegenerate;

  /// Invoked when falling back to standard username/password login.
  final VoidCallback onUsePasswordFallback;

  /// Invoked when jumping to **Network & VPN** after a fail-closed VPN block.
  final VoidCallback onOpenNetworkSettings;

  /// Invoked when dismissing the dialog via **Cancel**.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final JellyfinQuickConnectPhase phase = quickConnectState.phase;

    return Wrap(
      alignment: WrapAlignment.end,
      spacing: OpenfinSpacing.small,
      runSpacing: OpenfinSpacing.small,
      children: <Widget>[
        if (phase == JellyfinQuickConnectPhase.expired)
          GlassActionButtonWidget(
            key: const ValueKey<String>(
              'jellyfin_quick_connect_regenerate_button',
            ),
            label: localizations.jellyfinQuickConnectGenerateNewButton,
            icon: Icons.refresh_rounded,
            autofocus: true,
            onPressed: onRetryOrRegenerate,
          ),
        if (phase == JellyfinQuickConnectPhase.disabledOnServer)
          GlassActionButtonWidget(
            key: const ValueKey<String>(
              'jellyfin_quick_connect_use_password_button',
            ),
            label: localizations.jellyfinQuickConnectUsePasswordButton,
            icon: Icons.password_rounded,
            autofocus: true,
            onPressed: onUsePasswordFallback,
          ),
        if (phase == JellyfinQuickConnectPhase.error &&
            quickConnectState.isVpnNotConnected &&
            canOpenNetworkSettings)
          GlassActionButtonWidget(
            key: const ValueKey<String>(
              'jellyfin_quick_connect_open_network_button',
            ),
            label: localizations.jellyfinQuickConnectOpenNetworkButton,
            icon: Icons.vpn_lock_rounded,
            autofocus: true,
            onPressed: onOpenNetworkSettings,
          ),
        if (phase == JellyfinQuickConnectPhase.error &&
            !quickConnectState.isVpnNotConnected)
          GlassActionButtonWidget(
            key: const ValueKey<String>('jellyfin_quick_connect_retry_button'),
            label: localizations.jellyfinQuickConnectRetryButton,
            icon: Icons.refresh_rounded,
            autofocus: true,
            onPressed: onRetryOrRegenerate,
          ),
        if (phase != JellyfinQuickConnectPhase.disabledOnServer)
          GlassActionButtonWidget(
            key: const ValueKey<String>('jellyfin_quick_connect_cancel_button'),
            label: localizations.jellyfinQuickConnectCancelButton,
            variant:
                phase == JellyfinQuickConnectPhase.waitingForApproval ||
                    phase == JellyfinQuickConnectPhase.initiating
                ? GlassButtonVariant.primary
                : GlassButtonVariant.secondary,
            autofocus: phase == JellyfinQuickConnectPhase.waitingForApproval,
            onPressed: onCancel,
          ),
      ],
    );
  }
}
