import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur `[Interface]` field group inside `WireguardProfileFormWidget`
/// rendering client `PrivateKey`, `Address` CIDR(s), optional tunnel `DNS`, and
/// `MTU`.
final class WireguardInterfaceFieldsSectionWidget extends StatelessWidget {
  /// Creates a [WireguardInterfaceFieldsSectionWidget].
  const WireguardInterfaceFieldsSectionWidget({
    required this.privateKeyController,
    required this.addressController,
    required this.dnsController,
    required this.mtuController,
    required this.isEditMode,
    required this.isSubmitting,
    required this.onPrivateKeyChanged,
    required this.onAddressChanged,
    required this.onDnsChanged,
    required this.onMtuChanged,
    this.privateKeyErrorText,
    this.addressErrorText,
    this.dnsErrorText,
    this.mtuErrorText,
    super.key,
  });

  /// Controller for `[Interface] PrivateKey`.
  final TextEditingController privateKeyController;

  /// Controller for comma-separated `[Interface] Address` CIDR blocks.
  final TextEditingController addressController;

  /// Controller for optional comma-separated `[Interface] DNS` IP literals.
  final TextEditingController dnsController;

  /// Controller for `[Interface] MTU`.
  final TextEditingController mtuController;

  /// Displays masked vault-secret placeholder copy when `true`.
  final bool isEditMode;

  /// Disables fields while validation or connection is running.
  final bool isSubmitting;

  /// Inline error for `PrivateKey`.
  final String? privateKeyErrorText;

  /// Inline error for `Address`.
  final String? addressErrorText;

  /// Inline error for `DNS`.
  final String? dnsErrorText;

  /// Inline error for `MTU`.
  final String? mtuErrorText;

  /// Callback clearing `PrivateKey` inline error on edit.
  final ValueChanged<String> onPrivateKeyChanged;

  /// Callback clearing `Address` inline error on edit.
  final ValueChanged<String> onAddressChanged;

  /// Callback clearing `DNS` inline error on edit.
  final ValueChanged<String> onDnsChanged;

  /// Callback clearing `MTU` inline error on edit.
  final ValueChanged<String> onMtuChanged;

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
          localizations.wireguardInterfaceSectionTitle,
          style: textTheme.titleSmall?.copyWith(color: colorScheme.primary),
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_private_key_field'),
          controller: privateKeyController,
          label: localizations.wireguardPrivateKeyLabel,
          hintText: isEditMode
              ? localizations.wireguardPrivateKeyEditPlaceholder
              : localizations.wireguardPrivateKeyHint,
          errorText: privateKeyErrorText,
          prefixIcon: Icons.vpn_key_outlined,
          obscureText: true,
          showPasswordTooltip: localizations.wireguardShowSecretTooltip,
          hidePasswordTooltip: localizations.wireguardHideSecretTooltip,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onPrivateKeyChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_address_field'),
          controller: addressController,
          label: localizations.wireguardAddressLabel,
          hintText: localizations.wireguardAddressHint,
          errorText: addressErrorText,
          prefixIcon: Icons.lan_outlined,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onAddressChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_dns_field'),
          controller: dnsController,
          label: localizations.wireguardDnsLabel,
          hintText: localizations.wireguardDnsHint,
          errorText: dnsErrorText,
          prefixIcon: Icons.dns_outlined,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onDnsChanged,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_mtu_field'),
          controller: mtuController,
          label: localizations.wireguardMtuLabel,
          hintText: localizations.wireguardMtuHint,
          errorText: mtuErrorText,
          prefixIcon: Icons.straighten_rounded,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !isSubmitting,
          onChanged: onMtuChanged,
        ),
      ],
    );
  }
}
