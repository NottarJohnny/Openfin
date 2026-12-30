import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/models/staged_server_endpoints.dart';
import '../../../l10n/generated/feature_settings_localizations.dart';
import 'network/dual_server_url_fields_widget.dart';

/// Callback signature submitted when the Seerr sign-in form passes local
/// validation.
typedef SeerrConnectFormSubmitCallback =
    Future<bool> Function({
      required String rawServerUrl,
      required SeerrAuthMode authMode,
      required String accountIdentifier,
      required String password,
      String? rawVpnServerUrl,
      bool useSameUrlForVpn,
    });

/// Zero-blur Glass form for first-time Seerr sign-in and expired-session
/// reconnection inside Settings → Integrations, supporting dual Web/VPN server
/// endpoints.
final class SeerrConnectionFormWidget extends StatefulWidget {
  /// Creates a [SeerrConnectionFormWidget].
  const SeerrConnectionFormWidget({
    required this.isReconnectMode,
    required this.isSubmitting,
    required this.onSubmit,
    this.activeTransportMode = NetworkTransportMode.web,
    this.isVpnCapabilityEnabled = true,
    this.allowedIpBlocks = const <IpCidrBlock>[],
    this.initialCredentials,
    this.stagedEndpoints,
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

  /// Optional existing passwordless credentials used to pre-fill server URLs,
  /// auth mode, and username on reconnection.
  final SeerrSessionCredentials? initialCredentials;

  /// Optional in-memory validated server URLs staged from Phone Companion
  /// onboarding awaiting sign-in.
  final StagedServerEndpoints? stagedEndpoints;

  /// Callback invoked after client-side URL and required-field validation pass.
  final SeerrConnectFormSubmitCallback onSubmit;

  /// Optional callback allowing the user to clear an expired configuration
  /// instead of reconnecting.
  final VoidCallback? onDisconnectPressed;

  @override
  State<SeerrConnectionFormWidget> createState() =>
      _SeerrConnectionFormWidgetState();
}

final class _SeerrConnectionFormWidgetState
    extends State<SeerrConnectionFormWidget> {
  late final TextEditingController _serverUrlController;
  late final TextEditingController _vpnServerUrlController;
  late final TextEditingController _identifierController;
  late final TextEditingController _passwordController;
  late SeerrAuthMode _selectedAuthMode;
  late bool _useSameUrlForVpn;

  String? _serverUrlError;
  String? _vpnServerUrlError;
  String? _identifierError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    final SeerrSessionCredentials? initial = widget.initialCredentials;
    final StagedServerEndpoints? staged = widget.stagedEndpoints;
    _serverUrlController = TextEditingController(
      text: staged?.webServerUrl ?? initial?.serverUrl ?? '',
    );
    _vpnServerUrlController = TextEditingController(
      text: staged?.vpnServerUrl ?? initial?.vpnServerUrl ?? '',
    );
    _identifierController = TextEditingController(
      text: initial?.username ?? '',
    );
    _passwordController = TextEditingController();
    _selectedAuthMode = initial?.authMode ?? SeerrAuthMode.jellyfin;
    _useSameUrlForVpn =
        staged?.useSameUrlForVpn ??
        initial?.useSameUrlForVpn ??
        (widget.activeTransportMode != NetworkTransportMode.vpn);
  }

  @override
  void didUpdateWidget(covariant SeerrConnectionFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final StagedServerEndpoints? previousStaged = oldWidget.stagedEndpoints;
    final StagedServerEndpoints? currentStaged = widget.stagedEndpoints;
    if (previousStaged != currentStaged && currentStaged != null) {
      _serverUrlController.text = currentStaged.webServerUrl;
      _vpnServerUrlController.text = currentStaged.vpnServerUrl ?? '';
      _useSameUrlForVpn = currentStaged.useSameUrlForVpn;
      _serverUrlError = null;
      _vpnServerUrlError = null;
      return;
    }

    final SeerrSessionCredentials? previous = oldWidget.initialCredentials;
    final SeerrSessionCredentials? current = widget.initialCredentials;
    if (previous != current && current != null) {
      if (_serverUrlController.text.trim().isEmpty) {
        _serverUrlController.text = current.serverUrl;
      }
      if (_vpnServerUrlController.text.trim().isEmpty &&
          current.vpnServerUrl != null) {
        _vpnServerUrlController.text = current.vpnServerUrl!;
      }
      if (_identifierController.text.trim().isEmpty) {
        _identifierController.text = current.username;
      }
      _selectedAuthMode = current.authMode;
      _useSameUrlForVpn = current.useSameUrlForVpn;
    }
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _vpnServerUrlController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (widget.isSubmitting) {
      return;
    }

    final String rawWebUrl = _serverUrlController.text.trim();
    final String rawVpnUrl = _vpnServerUrlController.text.trim();
    final String identifier = _identifierController.text.trim();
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

    final String? nextIdentifierError = identifier.isEmpty
        ? localizations.seerrValidationIdentifierRequired
        : null;
    final String? nextPasswordError = password.isEmpty
        ? localizations.seerrValidationPasswordRequired
        : null;

    setState(() {
      _serverUrlError = nextWebUrlError;
      _vpnServerUrlError = nextVpnUrlError;
      _identifierError = nextIdentifierError;
      _passwordError = nextPasswordError;
    });

    if (nextWebUrlError != null ||
        nextVpnUrlError != null ||
        nextIdentifierError != null ||
        nextPasswordError != null) {
      return;
    }

    final bool didConnect = await widget.onSubmit(
      rawServerUrl: rawWebUrl,
      rawVpnServerUrl: effectiveSameUrl ? null : rawVpnUrl,
      useSameUrlForVpn: effectiveSameUrl,
      authMode: _selectedAuthMode,
      accountIdentifier: identifier,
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
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final bool isJellyfinMode = _selectedAuthMode == SeerrAuthMode.jellyfin;
    final String submitLabel = widget.isSubmitting
        ? localizations.seerrConnectingButton
        : (widget.isReconnectMode
              ? localizations.seerrReconnectButton
              : localizations.seerrConnectButton);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DualServerUrlFieldsWidget(
          webUrlFieldKey: const ValueKey<String>('seerr_server_url_field'),
          vpnUrlFieldKey: const ValueKey<String>('seerr_vpn_server_url_field'),
          useSameUrlSwitchKey: const ValueKey<String>(
            'seerr_use_same_url_switch',
          ),
          webUrlController: _serverUrlController,
          vpnUrlController: _vpnServerUrlController,
          useSameUrlForVpn: _useSameUrlForVpn,
          isVpnCapabilityEnabled: widget.isVpnCapabilityEnabled,
          preferVpnUrlFirst:
              widget.activeTransportMode == NetworkTransportMode.vpn,
          enabled: !widget.isSubmitting,
          sharedUrlLabel: localizations.seerrServerUrlLabel,
          sharedUrlHint: localizations.seerrServerUrlHint,
          sharedUrlHelper: localizations.seerrServerUrlHelper,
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
        Text(
          localizations.seerrAuthModeLabel,
          style: textTheme.labelLarge?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        GlassSegmentedControlWidget<SeerrAuthMode>(
          key: const ValueKey<String>('seerr_auth_mode_selector'),
          selectedValue: _selectedAuthMode,
          isPill: true,
          autoCollapseInactiveLabels: true,
          options: <GlassSegmentedOption<SeerrAuthMode>>[
            GlassSegmentedOption<SeerrAuthMode>(
              value: SeerrAuthMode.jellyfin,
              label: localizations.seerrAuthModeJellyfin,
              icon: Icons.movie_filter_outlined,
            ),
            GlassSegmentedOption<SeerrAuthMode>(
              value: SeerrAuthMode.local,
              label: localizations.seerrAuthModeLocal,
              icon: Icons.person_outline_rounded,
            ),
          ],
          onValueChanged: (SeerrAuthMode selectedMode) {
            if (widget.isSubmitting) {
              return;
            }
            setState(() {
              _selectedAuthMode = selectedMode;
              _identifierError = null;
            });
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('seerr_identifier_field'),
          controller: _identifierController,
          label: isJellyfinMode
              ? localizations.seerrUsernameLabel
              : localizations.seerrEmailLabel,
          hintText: isJellyfinMode
              ? localizations.seerrUsernameHint
              : localizations.seerrEmailHint,
          errorText: _identifierError,
          prefixIcon: isJellyfinMode
              ? Icons.badge_outlined
              : Icons.email_outlined,
          keyboardType: isJellyfinMode
              ? TextInputType.text
              : TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: <String>[
            isJellyfinMode ? AutofillHints.username : AutofillHints.email,
          ],
          onChanged: (_) {
            if (_identifierError != null) {
              setState(() => _identifierError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('seerr_password_field'),
          controller: _passwordController,
          label: localizations.seerrPasswordLabel,
          hintText: localizations.seerrPasswordHint,
          helperText: localizations.seerrPasswordHelper,
          errorText: _passwordError,
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: true,
          showPasswordTooltip: localizations.seerrShowPasswordTooltip,
          hidePasswordTooltip: localizations.seerrHidePasswordTooltip,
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
              key: const ValueKey<String>('seerr_submit_button'),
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
                key: const ValueKey<String>('seerr_form_disconnect_button'),
                label: localizations.seerrDisconnectButton,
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
