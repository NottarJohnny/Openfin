import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import 'network/dual_server_url_fields_widget.dart';

/// Callback signature submitted when the Jellyfin sign-in form passes local
/// validation.
typedef JellyfinConnectFormSubmitCallback =
    Future<bool> Function({
      required String rawServerUrl,
      required String username,
      required String password,
      String? rawVpnServerUrl,
      bool useSameUrlForVpn,
    });

/// Zero-blur Glass form for first-time Jellyfin sign-in and expired-session
/// reconnection inside Settings → Integrations, supporting dual Web/VPN server
/// endpoints.
final class JellyfinConnectionFormWidget extends StatefulWidget {
  /// Creates a [JellyfinConnectionFormWidget].
  const JellyfinConnectionFormWidget({
    required this.isReconnectMode,
    required this.isSubmitting,
    required this.onSubmit,
    this.activeTransportMode = NetworkTransportMode.web,
    this.isVpnCapabilityEnabled = true,
    this.allowedIpBlocks = const <IpCidrBlock>[],
    this.initialCredentials,
    this.onDisconnectPressed,
    super.key,
  });

  /// Renders **Reconnect** copy and optional **Disconnect** action when `true`.
  final bool isReconnectMode;

  /// Disables editing and shows progress copy while authentication is active.
  final bool isSubmitting;

  /// Currently active network transport mode (`web` or `vpn`).
  final NetworkTransportMode activeTransportMode;

  /// Whether `capability.vpn.wireguard.enabled` is currently enabled.
  final bool isVpnCapabilityEnabled;

  /// Active WireGuard `AllowedIPs` CIDR blocks for VPN URL validation.
  final List<IpCidrBlock> allowedIpBlocks;

  /// Optional existing passwordless credentials used to pre-fill server URLs
  /// and username on reconnection.
  final JellyfinSessionCredentials? initialCredentials;

  /// Callback invoked after client-side URL and required-field validation pass.
  final JellyfinConnectFormSubmitCallback onSubmit;

  /// Optional callback allowing the user to clear an expired configuration
  /// instead of reconnecting.
  final VoidCallback? onDisconnectPressed;

  @override
  State<JellyfinConnectionFormWidget> createState() =>
      _JellyfinConnectionFormWidgetState();
}

final class _JellyfinConnectionFormWidgetState
    extends State<JellyfinConnectionFormWidget> {
  late final TextEditingController _serverUrlController;
  late final TextEditingController _vpnServerUrlController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late bool _useSameUrlForVpn;

  String? _serverUrlError;
  String? _vpnServerUrlError;
  String? _usernameError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    final JellyfinSessionCredentials? initial = widget.initialCredentials;
    _serverUrlController = TextEditingController(
      text: initial?.serverUrl ?? '',
    );
    _vpnServerUrlController = TextEditingController(
      text: initial?.vpnServerUrl ?? '',
    );
    _usernameController = TextEditingController(text: initial?.username ?? '');
    _passwordController = TextEditingController();
    _useSameUrlForVpn =
        initial?.useSameUrlForVpn ??
        (widget.activeTransportMode != NetworkTransportMode.vpn);
  }

  @override
  void didUpdateWidget(covariant JellyfinConnectionFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final JellyfinSessionCredentials? previous = oldWidget.initialCredentials;
    final JellyfinSessionCredentials? current = widget.initialCredentials;
    if (previous != current && current != null) {
      if (_serverUrlController.text.trim().isEmpty) {
        _serverUrlController.text = current.serverUrl;
      }
      if (_vpnServerUrlController.text.trim().isEmpty &&
          current.vpnServerUrl != null) {
        _vpnServerUrlController.text = current.vpnServerUrl!;
      }
      if (_usernameController.text.trim().isEmpty) {
        _usernameController.text = current.username;
      }
      _useSameUrlForVpn = current.useSameUrlForVpn;
    }
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _vpnServerUrlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (widget.isSubmitting) {
      return;
    }

    final String rawWebUrl = _serverUrlController.text.trim();
    final String rawVpnUrl = _vpnServerUrlController.text.trim();
    final String username = _usernameController.text.trim();
    final String password = _passwordController.text;
    final bool effectiveSameUrl =
        !widget.isVpnCapabilityEnabled || _useSameUrlForVpn;

    String? nextWebUrlError;
    String? nextVpnUrlError;

    if (effectiveSameUrl) {
      if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawWebUrl)) {
        nextWebUrlError = localizations.errorInsecureHttpUrlRejected;
      } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
            rawWebUrl,
          ) ==
          null) {
        nextWebUrlError = localizations.errorInvalidServerUrl;
      }
    } else {
      if (rawWebUrl.isNotEmpty) {
        if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawWebUrl)) {
          nextWebUrlError = localizations.errorInsecureHttpUrlRejected;
        } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(
              rawWebUrl,
            ) ==
            null) {
          nextWebUrlError = localizations.errorInvalidServerUrl;
        }
      }
      if (rawVpnUrl.isEmpty) {
        nextVpnUrlError = localizations.errorMissingVpnModeServerUrl;
      } else if (OpenfinServerUrlValidator.tryNormalizeVpnUserInputUrl(
            rawVpnUrl,
            allowedIpBlocks: widget.allowedIpBlocks,
          ) ==
          null) {
        nextVpnUrlError = localizations.errorDisallowedVpnServerUrl;
      }
    }

    final String? nextUsernameError = username.isEmpty
        ? localizations.jellyfinValidationUsernameRequired
        : null;
    final String? nextPasswordError = password.isEmpty
        ? localizations.jellyfinValidationPasswordRequired
        : null;

    setState(() {
      _serverUrlError = nextWebUrlError;
      _vpnServerUrlError = nextVpnUrlError;
      _usernameError = nextUsernameError;
      _passwordError = nextPasswordError;
    });

    if (nextWebUrlError != null ||
        nextVpnUrlError != null ||
        nextUsernameError != null ||
        nextPasswordError != null) {
      return;
    }

    final bool didConnect = await widget.onSubmit(
      rawServerUrl: rawWebUrl,
      rawVpnServerUrl: effectiveSameUrl ? null : rawVpnUrl,
      useSameUrlForVpn: effectiveSameUrl,
      username: username,
      password: password,
    );
    if (didConnect && mounted) {
      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final String submitLabel = widget.isSubmitting
        ? localizations.jellyfinConnectingButton
        : (widget.isReconnectMode
              ? localizations.jellyfinReconnectButton
              : localizations.jellyfinConnectButton);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DualServerUrlFieldsWidget(
          webUrlFieldKey: const ValueKey<String>('jellyfin_server_url_field'),
          vpnUrlFieldKey: const ValueKey<String>(
            'jellyfin_vpn_server_url_field',
          ),
          useSameUrlSwitchKey: const ValueKey<String>(
            'jellyfin_use_same_url_switch',
          ),
          webUrlController: _serverUrlController,
          vpnUrlController: _vpnServerUrlController,
          useSameUrlForVpn: _useSameUrlForVpn,
          isVpnCapabilityEnabled: widget.isVpnCapabilityEnabled,
          preferVpnUrlFirst:
              widget.activeTransportMode == NetworkTransportMode.vpn,
          enabled: !widget.isSubmitting,
          sharedUrlLabel: localizations.jellyfinServerUrlLabel,
          sharedUrlHint: localizations.jellyfinServerUrlHint,
          sharedUrlHelper: localizations.jellyfinServerUrlHelper,
          webUrlErrorText: _serverUrlError,
          vpnUrlErrorText: _vpnServerUrlError,
          onUseSameUrlChanged: (bool nextValue) {
            setState(() {
              _useSameUrlForVpn = nextValue;
              _serverUrlError = null;
              _vpnServerUrlError = null;
            });
          },
          onWebUrlChanged: (_) {
            if (_serverUrlError != null) {
              setState(() => _serverUrlError = null);
            }
          },
          onVpnUrlChanged: (_) {
            if (_vpnServerUrlError != null) {
              setState(() => _vpnServerUrlError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('jellyfin_username_field'),
          controller: _usernameController,
          label: localizations.jellyfinUsernameLabel,
          hintText: localizations.jellyfinUsernameHint,
          errorText: _usernameError,
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: const <String>[AutofillHints.username],
          onChanged: (_) {
            if (_usernameError != null) {
              setState(() => _usernameError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('jellyfin_password_field'),
          controller: _passwordController,
          label: localizations.jellyfinPasswordLabel,
          hintText: localizations.jellyfinPasswordHint,
          helperText: localizations.jellyfinPasswordHelper,
          errorText: _passwordError,
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: true,
          showPasswordTooltip: localizations.jellyfinShowPasswordTooltip,
          hidePasswordTooltip: localizations.jellyfinHidePasswordTooltip,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: const <String>[AutofillHints.password],
          onChanged: (_) {
            if (_passwordError != null) {
              setState(() => _passwordError = null);
            }
          },
          onSubmitted: (_) => _handleSubmit(localizations),
        ),
        const SizedBox(height: OpenfinSpacing.large),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('jellyfin_submit_button'),
              label: submitLabel,
              icon: widget.isReconnectMode
                  ? Icons.refresh_rounded
                  : Icons.login_rounded,
              onPressed: widget.isSubmitting
                  ? null
                  : () => _handleSubmit(localizations),
            ),
            if (widget.onDisconnectPressed != null)
              GlassActionButtonWidget(
                key: const ValueKey<String>('jellyfin_form_disconnect_button'),
                label: localizations.jellyfinDisconnectButton,
                icon: Icons.logout_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: widget.isSubmitting
                    ? null
                    : widget.onDisconnectPressed,
              ),
          ],
        ),
      ],
    );
  }
}
