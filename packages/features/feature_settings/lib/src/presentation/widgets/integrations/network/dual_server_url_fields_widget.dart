import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Reusable zero-blur dual-URL form control shared across
/// `JellyfinConnectionFormWidget`, `SeerrConnectionFormWidget`, and
/// `ServerEndpointEditDialogWidget`.
///
/// Combines:
/// 1. A `"Use same URL as Web mode"` [GlassSwitchTileWidget] (enabled by
///    default for split-DNS / single-domain setups),
/// 2. The primary/Web HTTPS [GlassTextFieldWidget], and
/// 3. The dedicated private/HTTPS VPN [GlassTextFieldWidget] revealed when
///    [useSameUrlForVpn] is toggled `false`.
final class DualServerUrlFieldsWidget extends StatelessWidget {
  /// Creates a [DualServerUrlFieldsWidget].
  const DualServerUrlFieldsWidget({
    required this.webUrlController,
    required this.vpnUrlController,
    required this.useSameUrlForVpn,
    required this.onUseSameUrlChanged,
    required this.sharedUrlLabel,
    required this.sharedUrlHint,
    required this.sharedUrlHelper,
    this.isVpnCapabilityEnabled = true,
    this.preferVpnUrlFirst = false,
    this.enabled = true,
    this.webUrlErrorText,
    this.vpnUrlErrorText,
    this.onWebUrlChanged,
    this.onVpnUrlChanged,
    this.webUrlFieldKey,
    this.vpnUrlFieldKey,
    this.useSameUrlSwitchKey,
    super.key,
  });

  /// Controller holding the Web Mode HTTPS server URL.
  final TextEditingController webUrlController;

  /// Controller holding the dedicated VPN Mode server URL.
  final TextEditingController vpnUrlController;

  /// Whether VPN mode reuses [webUrlController] (`true`) or uses
  /// [vpnUrlController] (`false`).
  final bool useSameUrlForVpn;

  /// Callback invoked when the `"Use same URL as Web mode"` switch changes.
  final ValueChanged<bool> onUseSameUrlChanged;

  /// Localized label shown on [webUrlController] when [useSameUrlForVpn] is
  /// `true` (for example `Server URL`).
  final String sharedUrlLabel;

  /// Localized hint shown on [webUrlController] when [useSameUrlForVpn] is
  /// `true`.
  final String sharedUrlHint;

  /// Localized helper text shown on [webUrlController] when [useSameUrlForVpn]
  /// is `true`.
  final String sharedUrlHelper;

  /// Hides the dual-URL toggle when `capability.vpn.wireguard.enabled` is OFF.
  final bool isVpnCapabilityEnabled;

  /// Places the dedicated VPN Mode Server URL input above the optional Web Mode
  /// HTTPS input when separate URLs are active in VPN transport mode.
  final bool preferVpnUrlFirst;

  /// Disables all inputs while an async request is in flight.
  final bool enabled;

  /// Optional inline validation error for the Web Mode URL input.
  final String? webUrlErrorText;

  /// Optional inline validation error for the VPN Mode URL input.
  final String? vpnUrlErrorText;

  /// Optional callback invoked when the Web Mode URL text changes.
  final ValueChanged<String>? onWebUrlChanged;

  /// Optional callback invoked when the VPN Mode URL text changes.
  final ValueChanged<String>? onVpnUrlChanged;

  /// Optional widget key attached to the Web/primary URL [GlassTextFieldWidget].
  final Key? webUrlFieldKey;

  /// Optional widget key attached to the VPN URL [GlassTextFieldWidget].
  final Key? vpnUrlFieldKey;

  /// Optional widget key attached to the [GlassSwitchTileWidget].
  final Key? useSameUrlSwitchKey;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool showSeparateVpnUrl = isVpnCapabilityEnabled && !useSameUrlForVpn;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (isVpnCapabilityEnabled) ...<Widget>[
          GlassSwitchTileWidget(
            key: useSameUrlSwitchKey,
            icon: Icons.vpn_lock_outlined,
            title: localizations.serverUrlUseSameForVpnTitle,
            subtitle: localizations.serverUrlUseSameForVpnSubtitle,
            value: useSameUrlForVpn,
            onChanged: enabled ? onUseSameUrlChanged : null,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        if (showSeparateVpnUrl && preferVpnUrlFirst) ...<Widget>[
          GlassTextFieldWidget(
            key: vpnUrlFieldKey,
            controller: vpnUrlController,
            label: localizations.serverUrlVpnModeLabel,
            hintText: localizations.serverUrlVpnModeHint,
            helperText: localizations.serverUrlVpnModeHelper,
            errorText: vpnUrlErrorText,
            prefixIcon: Icons.shield_outlined,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            enabled: enabled,
            onChanged: onVpnUrlChanged,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
        ],
        GlassTextFieldWidget(
          key: webUrlFieldKey,
          controller: webUrlController,
          label: showSeparateVpnUrl
              ? localizations.serverUrlWebModeOptionalLabel
              : sharedUrlLabel,
          hintText: showSeparateVpnUrl
              ? localizations.serverUrlWebModeHint
              : sharedUrlHint,
          helperText: showSeparateVpnUrl
              ? localizations.serverUrlWebModeHelper
              : sharedUrlHelper,
          errorText: webUrlErrorText,
          prefixIcon: Icons.language_rounded,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: enabled,
          onChanged: onWebUrlChanged,
        ),
        if (showSeparateVpnUrl && !preferVpnUrlFirst) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.medium),
          GlassTextFieldWidget(
            key: vpnUrlFieldKey,
            controller: vpnUrlController,
            label: localizations.serverUrlVpnModeLabel,
            hintText: localizations.serverUrlVpnModeHint,
            helperText: localizations.serverUrlVpnModeHelper,
            errorText: vpnUrlErrorText,
            prefixIcon: Icons.shield_outlined,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            enabled: enabled,
            onChanged: onVpnUrlChanged,
          ),
        ],
      ],
    );
  }
}
