import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import 'dual_server_url_fields_widget.dart';

/// Callback signature invoked when [ServerEndpointEditDialogWidget] saves
/// updated dual Web/VPN endpoints.
typedef SaveServerEndpointsCallback =
    Future<bool> Function({
      required String rawWebServerUrl,
      required String? rawVpnServerUrl,
      required bool useSameUrlForVpn,
    });

/// Passwordless elevated Glass dialog allowing an already-configured Jellyfin
/// or Seerr session to edit its Web and VPN server URLs non-destructively
/// without clearing stored authentication tokens or cookies.
final class ServerEndpointEditDialogWidget extends StatefulWidget {
  /// Creates a [ServerEndpointEditDialogWidget].
  const ServerEndpointEditDialogWidget({
    required this.initialWebServerUrl,
    required this.initialVpnServerUrl,
    required this.initialUseSameUrlForVpn,
    required this.allowedIpBlocks,
    required this.onSave,
    super.key,
  });

  /// Initial Web Mode HTTPS server URL.
  final String initialWebServerUrl;

  /// Initial dedicated VPN Mode server URL, if configured.
  final String? initialVpnServerUrl;

  /// Initial `"Use same URL as Web mode"` toggle value.
  final bool initialUseSameUrlForVpn;

  /// Active WireGuard `AllowedIPs` CIDR blocks used to validate private VPN
  /// URLs.
  final List<IpCidrBlock> allowedIpBlocks;

  /// Async persistence callback updating the stored credentials record.
  final SaveServerEndpointsCallback onSave;

  /// Shows [ServerEndpointEditDialogWidget] inside a modal route.
  static Future<bool> show({
    required BuildContext context,
    required String initialWebServerUrl,
    required String? initialVpnServerUrl,
    required bool initialUseSameUrlForVpn,
    required List<IpCidrBlock> allowedIpBlocks,
    required SaveServerEndpointsCallback onSave,
  }) async {
    final bool? didSave = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => ServerEndpointEditDialogWidget(
        initialWebServerUrl: initialWebServerUrl,
        initialVpnServerUrl: initialVpnServerUrl,
        initialUseSameUrlForVpn: initialUseSameUrlForVpn,
        allowedIpBlocks: allowedIpBlocks,
        onSave: onSave,
      ),
    );
    return didSave ?? false;
  }

  @override
  State<ServerEndpointEditDialogWidget> createState() =>
      _ServerEndpointEditDialogWidgetState();
}

final class _ServerEndpointEditDialogWidgetState
    extends State<ServerEndpointEditDialogWidget> {
  late final TextEditingController _webUrlController;
  late final TextEditingController _vpnUrlController;
  late bool _useSameUrlForVpn;
  bool _isSaving = false;
  String? _webUrlError;
  String? _vpnUrlError;

  @override
  void initState() {
    super.initState();
    _webUrlController = TextEditingController(text: widget.initialWebServerUrl);
    _vpnUrlController = TextEditingController(
      text: widget.initialVpnServerUrl ?? '',
    );
    _useSameUrlForVpn = widget.initialUseSameUrlForVpn;
  }

  @override
  void dispose() {
    _webUrlController.dispose();
    _vpnUrlController.dispose();
    super.dispose();
  }

  Future<void> _handleSave(FeatureSettingsLocalizations localizations) async {
    if (_isSaving) {
      return;
    }

    final String rawWebUrl = _webUrlController.text.trim();
    final String rawVpnUrl = _vpnUrlController.text.trim();
    String? nextWebError;
    String? nextVpnError;

    if (_useSameUrlForVpn) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawWebUrl)) {
        nextWebError = localizations.errorInsecureHttpUrlRejected;
      } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            rawWebUrl,
          ) ==
          null) {
        nextWebError = localizations.errorInvalidServerUrl;
      }
    } else {
      if (rawWebUrl.isNotEmpty) {
        if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawWebUrl)) {
          nextWebError = localizations.errorInsecureHttpUrlRejected;
        } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
              rawWebUrl,
            ) ==
            null) {
          nextWebError = localizations.errorInvalidServerUrl;
        }
      }
      if (rawVpnUrl.isEmpty) {
        nextVpnError = localizations.errorMissingVpnModeServerUrl;
      } else if (OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
            rawVpnUrl,
            allowedIpBlocks: widget.allowedIpBlocks,
          ) ==
          null) {
        nextVpnError = localizations.errorDisallowedVpnServerUrl;
      }
    }

    setState(() {
      _webUrlError = nextWebError;
      _vpnUrlError = nextVpnError;
    });

    if (nextWebError != null || nextVpnError != null) {
      return;
    }

    setState(() => _isSaving = true);
    final bool saved = await widget.onSave(
      rawWebServerUrl: rawWebUrl,
      rawVpnServerUrl: _useSameUrlForVpn ? null : rawVpnUrl,
      useSameUrlForVpn: _useSameUrlForVpn,
    );
    if (!mounted) {
      return;
    }
    if (saved) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    return GlassModalDialogWidget(
      title: localizations.serverEditEndpointsDialogTitle,
      closeTooltip: localizations.serverEditEndpointsCloseTooltip,
      body: DualServerUrlFieldsWidget(
        webUrlFieldKey: const ValueKey<String>('dialog_web_server_url_field'),
        vpnUrlFieldKey: const ValueKey<String>('dialog_vpn_server_url_field'),
        useSameUrlSwitchKey: const ValueKey<String>(
          'dialog_use_same_url_for_vpn_switch',
        ),
        webUrlController: _webUrlController,
        vpnUrlController: _vpnUrlController,
        useSameUrlForVpn: _useSameUrlForVpn,
        enabled: !_isSaving,
        sharedUrlLabel: localizations.serverUrlWebModeLabel,
        sharedUrlHint: localizations.serverUrlWebModeHint,
        sharedUrlHelper: localizations.jellyfinServerUrlHelper,
        webUrlErrorText: _webUrlError,
        vpnUrlErrorText: _vpnUrlError,
        onUseSameUrlChanged: (bool nextValue) {
          setState(() {
            _useSameUrlForVpn = nextValue;
            _webUrlError = null;
            _vpnUrlError = null;
          });
        },
        onWebUrlChanged: (_) {
          if (_webUrlError != null) {
            setState(() => _webUrlError = null);
          }
        },
        onVpnUrlChanged: (_) {
          if (_vpnUrlError != null) {
            setState(() => _vpnUrlError = null);
          }
        },
      ),
      footer: Wrap(
        alignment: WrapAlignment.end,
        spacing: OpenfinSpacing.small,
        runSpacing: OpenfinSpacing.small,
        children: <Widget>[
          GlassActionButtonWidget(
            key: const ValueKey<String>('dialog_cancel_endpoints_button'),
            label: localizations.serverEditEndpointsCancelAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _isSaving
                ? null
                : () => Navigator.of(context).pop(false),
          ),
          GlassActionButtonWidget(
            key: const ValueKey<String>('dialog_save_endpoints_button'),
            label: localizations.serverEditEndpointsSaveAction,
            icon: Icons.check_rounded,
            onPressed: _isSaving ? null : () => _handleSave(localizations),
          ),
        ],
      ),
    );
  }
}
