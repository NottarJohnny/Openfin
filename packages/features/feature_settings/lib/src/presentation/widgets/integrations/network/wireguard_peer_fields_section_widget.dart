import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur `[Peer]` field group inside `WireguardProfileFormWidget` rendering
/// server `PublicKey`, optional `PresharedKey`, UDP `Endpoint`, `AllowedIPs`
/// CIDR(s), and optional `PersistentKeepalive`.
final class WireguardPeerFieldsSectionWidget extends StatelessWidget {
  /// Creates a [WireguardPeerFieldsSectionWidget].
  const WireguardPeerFieldsSectionWidget({
    required this.publicKeyController,
    required this.presharedKeyController,
    required this.endpointController,
    required this.allowedIpsController,
    required this.keepaliveController,
    required this.hasStoredPresharedKey,
    required this.isSubmitting,
    required this.onPublicKeyChanged,
    required this.onPresharedKeyChanged,
    required this.onEndpointChanged,
    required this.onAllowedIpsChanged,
    required this.onKeepaliveChanged,
    this.publicKeyErrorText,
    this.presharedKeyErrorText,
    this.endpointErrorText,
    this.allowedIpsErrorText,
    this.keepaliveErrorText,
    super.key,
  });

  /// Controller for `[Peer] PublicKey`.
  final TextEditingController publicKeyController;

  /// Controller for optional `[Peer] PresharedKey`.
  final TextEditingController presharedKeyController;

  /// Controller for `[Peer] Endpoint` (`host:port`).
  final TextEditingController endpointController;

  /// Controller for comma-separated `[Peer] AllowedIPs` CIDR blocks.
  final TextEditingController allowedIpsController;

  /// Controller for optional `[Peer] PersistentKeepalive` seconds.
  final TextEditingController keepaliveController;

  /// Displays masked vault-secret placeholder on `PresharedKey` when `true`.
  final bool hasStoredPresharedKey;

  /// Disables fields while validation or connection is running.
  final bool isSubmitting;

  /// Inline error for `PublicKey`.
  final String? publicKeyErrorText;

  /// Inline error for `PresharedKey`.
  final String? presharedKeyErrorText;

  /// Inline error for `Endpoint`.
  final String? endpointErrorText;

  /// Inline error for `AllowedIPs`.
  final String? allowedIpsErrorText;

  /// Inline error for `PersistentKeepalive`.
  final String? keepaliveErrorText;

  /// Callback clearing `PublicKey` inline error on edit.
  final ValueChanged<String> onPublicKeyChanged;

  /// Callback clearing `PresharedKey` inline error on edit.
  final ValueChanged<String> onPresharedKeyChanged;

  /// Callback clearing `Endpoint` inline error on edit.
  final ValueChanged<String> onEndpointChanged;

  /// Callback clearing `AllowedIPs` inline error on edit.
  final ValueChanged<String> onAllowedIpsChanged;

  /// Callback clearing `PersistentKeepalive` inline error on edit.
  final ValueChanged<String> onKeepaliveChanged;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          localizations.wireguardPeerSectionTitle,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.primary),
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_public_key_field'),
          controller: publicKeyController,
          label: localizations.wireguardPublicKeyLabel,
          hintText: localizations.wireguardPublicKeyHint,
          errorText: publicKeyErrorText,
          prefixIcon: Icons.key_rounded,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onPublicKeyChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_preshared_key_field'),
          controller: presharedKeyController,
          label: localizations.wireguardPresharedKeyLabel,
          hintText: hasStoredPresharedKey
              ? localizations.wireguardPresharedKeyEditPlaceholder
              : localizations.wireguardPresharedKeyHint,
          errorText: presharedKeyErrorText,
          prefixIcon: Icons.enhanced_encryption_outlined,
          obscureText: true,
          showPasswordTooltip: localizations.wireguardShowSecretTooltip,
          hidePasswordTooltip: localizations.wireguardHideSecretTooltip,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onPresharedKeyChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_endpoint_field'),
          controller: endpointController,
          label: localizations.wireguardEndpointLabel,
          hintText: localizations.wireguardEndpointHint,
          errorText: endpointErrorText,
          prefixIcon: Icons.router_outlined,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onEndpointChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_allowed_ips_field'),
          controller: allowedIpsController,
          label: localizations.wireguardAllowedIpsLabel,
          hintText: localizations.wireguardAllowedIpsHint,
          errorText: allowedIpsErrorText,
          prefixIcon: Icons.alt_route_rounded,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onAllowedIpsChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_keepalive_field'),
          controller: keepaliveController,
          label: localizations.wireguardKeepaliveLabel,
          hintText: localizations.wireguardKeepaliveHint,
          errorText: keepaliveErrorText,
          prefixIcon: Icons.timer_outlined,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onKeepaliveChanged,
        ),
      ],
    );
  }
}
