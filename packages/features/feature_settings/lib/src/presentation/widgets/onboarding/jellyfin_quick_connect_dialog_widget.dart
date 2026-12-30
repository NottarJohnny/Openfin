import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/onboarding/jellyfin_quick_connect_notifier.dart';
import '../../state/jellyfin_quick_connect_phase.dart';
import '../../state/jellyfin_quick_connect_view_state.dart';
import 'jellyfin_quick_connect_dialog_body_widget.dart';
import 'jellyfin_quick_connect_dialog_footer_widget.dart';

/// Elevated Glass modal dialog presenting the 10-foot legible 6-digit Jellyfin
/// Quick Connect pairing code, live 3-second polling status, 5-minute countdown,
/// disabled-server fallback notice, fail-closed VPN link, and automatic
/// `BACK`/background/flag-off secret wiping and dismissal.
final class JellyfinQuickConnectDialogWidget extends ConsumerStatefulWidget {
  /// Creates a [JellyfinQuickConnectDialogWidget].
  const JellyfinQuickConnectDialogWidget({
    required this.rawWebServerUrl,
    this.rawVpnServerUrl,
    this.useSameUrlForVpn = true,
    this.onOpenNetworkSettings,
    this.autoStartOnMount = true,
    super.key,
  });

  /// Raw Web Mode HTTPS Jellyfin server URL entered or staged.
  final String rawWebServerUrl;

  /// Optional raw VPN Mode Jellyfin server URL.
  final String? rawVpnServerUrl;

  /// Whether Web and VPN modes share [rawWebServerUrl].
  final bool useSameUrlForVpn;

  /// Optional callback jumping directly to **Settings → Integrations →
  /// Network & VPN** when the fail-closed VPN gate blocks Quick Connect.
  final VoidCallback? onOpenNetworkSettings;

  /// Automatically calls `startQuickConnect(...)` after Frame 1 when `true`.
  final bool autoStartOnMount;

  /// Opens [JellyfinQuickConnectDialogWidget] as an elevated Glass modal.
  static Future<void> show({
    required BuildContext context,
    required String rawWebServerUrl,
    String? rawVpnServerUrl,
    bool useSameUrlForVpn = true,
    VoidCallback? onOpenNetworkSettings,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) => JellyfinQuickConnectDialogWidget(
        rawWebServerUrl: rawWebServerUrl,
        rawVpnServerUrl: rawVpnServerUrl,
        useSameUrlForVpn: useSameUrlForVpn,
        onOpenNetworkSettings: onOpenNetworkSettings,
      ),
    );
  }

  @override
  ConsumerState<JellyfinQuickConnectDialogWidget> createState() =>
      _JellyfinQuickConnectDialogWidgetState();
}

final class _JellyfinQuickConnectDialogWidgetState
    extends ConsumerState<JellyfinQuickConnectDialogWidget>
    with WidgetsBindingObserver {
  bool _hasDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoStartOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) {
          return;
        }
        unawaited(
          ref
              .read(jellyfinQuickConnectProvider.notifier)
              .startQuickConnect(
                rawWebServerUrl: widget.rawWebServerUrl,
                rawVpnServerUrl: widget.rawVpnServerUrl,
                useSameUrlForVpn: widget.useSameUrlForVpn,
              ),
        );
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycleState) {
    if ((lifecycleState == AppLifecycleState.paused ||
            lifecycleState == AppLifecycleState.detached) &&
        mounted) {
      ref.read(jellyfinQuickConnectProvider.notifier).handleAppBackgrounded();
    }
  }

  void _cancelIfNeeded(String reason) {
    if (_hasDismissed) {
      return;
    }
    _hasDismissed = true;
    ref
        .read(jellyfinQuickConnectProvider.notifier)
        .cancelSession(reason: reason);
  }

  void _closeDialog({
    required String reason,
    bool openNetworkSettings = false,
  }) {
    _cancelIfNeeded(reason);
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
    if (openNetworkSettings) {
      widget.onOpenNetworkSettings?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final JellyfinQuickConnectViewState quickConnectState = ref.watch(
      jellyfinQuickConnectProvider,
    );

    ref.listen<JellyfinQuickConnectPhase>(
      jellyfinQuickConnectProvider.select(
        (JellyfinQuickConnectViewState viewState) => viewState.phase,
      ),
      (JellyfinQuickConnectPhase? previous, JellyfinQuickConnectPhase next) {
        if (!mounted || _hasDismissed) {
          return;
        }
        if (next == JellyfinQuickConnectPhase.succeeded) {
          _hasDismissed = true;
          ref
              .read(jellyfinQuickConnectProvider.notifier)
              .cancelSession(reason: 'completed');
          final NavigatorState navigator = Navigator.of(context);
          if (navigator.canPop()) {
            navigator.pop();
          }
          return;
        }
        // WHY: External teardown paths (app backgrounding or live disabling of
        // `capability.jellyfin.quick_connect`) reset the notifier phase back to
        // `idle`. Dismiss any open modal route immediately so TV D-Pad focus
        // returns cleanly to Settings instead of leaving a stranded spinner.
        if (previous != null &&
            previous != JellyfinQuickConnectPhase.idle &&
            next == JellyfinQuickConnectPhase.idle) {
          _hasDismissed = true;
          final NavigatorState navigator = Navigator.of(context);
          if (navigator.canPop()) {
            navigator.pop();
          }
        }
      },
    );

    return PopScope(
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          _cancelIfNeeded('dialog_popped');
        }
      },
      child: GlassModalDialogWidget(
        key: const ValueKey<String>('jellyfin_quick_connect_dialog'),
        title: localizations.jellyfinQuickConnectDialogTitle,
        closeTooltip: localizations.jellyfinQuickConnectCancelButton,
        onClose: () => _closeDialog(reason: 'user_cancelled'),
        body: ModuleErrorBoundaryWidget(
          moduleId: 'settings.onboarding.jellyfin_quick_connect',
          moduleName: localizations.jellyfinQuickConnectDialogTitle,
          fallbackTitle: localizations.moduleErrorFallbackTitle,
          fallbackMessage: localizations.moduleErrorFallbackMessage,
          retryLabel: localizations.moduleErrorRetryButton,
          builder: (BuildContext boundaryContext) =>
              JellyfinQuickConnectDialogBodyWidget(
                quickConnectState: quickConnectState,
              ),
        ),
        footer: JellyfinQuickConnectDialogFooterWidget(
          quickConnectState: quickConnectState,
          canOpenNetworkSettings: widget.onOpenNetworkSettings != null,
          onRetryOrRegenerate: () {
            _hasDismissed = false;
            unawaited(
              ref
                  .read(jellyfinQuickConnectProvider.notifier)
                  .retryOrRegenerate(),
            );
          },
          onUsePasswordFallback: () =>
              _closeDialog(reason: 'fallback_to_password'),
          onOpenNetworkSettings: () => _closeDialog(
            reason: 'open_network_settings',
            openNetworkSettings: true,
          ),
          onCancel: () => _closeDialog(reason: 'user_cancelled'),
        ),
      ),
    );
  }
}
