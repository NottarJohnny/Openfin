import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import 'wireguard_interface_fields_section_widget.dart';
import 'wireguard_peer_fields_section_widget.dart';

/// Callback signature invoked when [WireguardProfileFormWidget] passes local
/// validation.
typedef SaveWireguardProfileFormCallback =
    Future<bool> Function({
      required String profileName,
      required String rawPrivateKey,
      required List<String> rawAddresses,
      required List<String> rawDnsServers,
      required int mtu,
      required String rawPeerPublicKey,
      required String? rawPresharedKey,
      required String rawEndpoint,
      required List<String> rawAllowedIps,
      required int? persistentKeepaliveSeconds,
    });

/// Zero-blur structured WireGuard `[Interface]` + `[Peer]` form supporting both
/// first-time manual entry and partial secret-preserving **Edit Profile**.
///
/// ### Secret Isolation Invariant
/// Stored `PrivateKey` and `PresharedKey` values from [existingProfile] are
/// **never** copied into text controllers. During edit mode, leaving secret
/// inputs blank instructs `NetworkTransportNotifier` to retain the encrypted
/// keys already stored in `SecureKeyValueStore`.
final class WireguardProfileFormWidget extends StatefulWidget {
  /// Creates a [WireguardProfileFormWidget].
  const WireguardProfileFormWidget({
    required this.isSubmitting,
    required this.onSave,
    required this.onCancel,
    this.existingProfile,
    super.key,
  });

  /// Optional existing profile being edited (non-secret fields pre-populated).
  final WireguardTunnelProfile? existingProfile;

  /// Disables inputs while vault persistence or handshake check is running.
  final bool isSubmitting;

  /// Callback validating, persisting, and connecting the profile.
  final SaveWireguardProfileFormCallback onSave;

  /// Callback closing the form without saving changes.
  final VoidCallback onCancel;

  @override
  State<WireguardProfileFormWidget> createState() =>
      _WireguardProfileFormWidgetState();
}

final class _WireguardProfileFormWidgetState
    extends State<WireguardProfileFormWidget> {
  late final TextEditingController _profileNameController;
  late final TextEditingController _privateKeyController;
  late final TextEditingController _addressController;
  late final TextEditingController _dnsController;
  late final TextEditingController _mtuController;
  late final TextEditingController _publicKeyController;
  late final TextEditingController _presharedKeyController;
  late final TextEditingController _endpointController;
  late final TextEditingController _allowedIpsController;
  late final TextEditingController _keepaliveController;

  String? _privateKeyError;
  String? _addressError;
  String? _dnsError;
  String? _mtuError;
  String? _publicKeyError;
  String? _presharedKeyError;
  String? _endpointError;
  String? _allowedIpsError;
  String? _keepaliveError;

  @override
  void initState() {
    super.initState();
    final WireguardTunnelProfile? existing = widget.existingProfile;
    _profileNameController = TextEditingController(
      text: existing?.profileName ?? '',
    );
    _privateKeyController = TextEditingController();
    _addressController = TextEditingController(
      text: existing?.interfaceConfig.addresses.join(', ') ?? '',
    );
    _dnsController = TextEditingController(
      text: existing?.interfaceConfig.dnsServers.join(', ') ?? '',
    );
    _mtuController = TextEditingController(
      text:
          (existing?.interfaceConfig.mtu ?? WireguardInterfaceConfig.defaultMtu)
              .toString(),
    );
    _publicKeyController = TextEditingController(
      text: existing?.peerConfig.publicKey ?? '',
    );
    _presharedKeyController = TextEditingController();
    _endpointController = TextEditingController(
      text: existing?.peerConfig.endpoint ?? '',
    );
    _allowedIpsController = TextEditingController(
      text: existing?.peerConfig.allowedIps.join(', ') ?? '',
    );
    _keepaliveController = TextEditingController(
      text: existing?.peerConfig.persistentKeepaliveSeconds?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _privateKeyController.clear();
    _presharedKeyController.clear();
    _profileNameController.dispose();
    _privateKeyController.dispose();
    _addressController.dispose();
    _dnsController.dispose();
    _mtuController.dispose();
    _publicKeyController.dispose();
    _presharedKeyController.dispose();
    _endpointController.dispose();
    _allowedIpsController.dispose();
    _keepaliveController.dispose();
    super.dispose();
  }

  static List<String> _splitCommaSeparated(String rawValue) {
    return rawValue
        .split(',')
        .map((String segment) => segment.trim())
        .where((String segment) => segment.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (widget.isSubmitting) {
      return;
    }

    final WireguardTunnelProfile? existing = widget.existingProfile;
    final String rawPrivateKey = _privateKeyController.text.trim();
    final String effectivePrivateKey = rawPrivateKey.isEmpty && existing != null
        ? existing.interfaceConfig.privateKey
        : rawPrivateKey;
    final List<String> addresses = _splitCommaSeparated(
      _addressController.text,
    );
    final List<String> dnsServers = _splitCommaSeparated(_dnsController.text);
    final String rawMtuText = _mtuController.text.trim();
    final int? parsedMtu = rawMtuText.isEmpty
        ? WireguardInterfaceConfig.defaultMtu
        : int.tryParse(rawMtuText);
    final String rawPublicKey = _publicKeyController.text.trim();
    final String rawPresharedKey = _presharedKeyController.text.trim();
    final String rawEndpoint = _endpointController.text.trim();
    final List<String> allowedIps = _splitCommaSeparated(
      _allowedIpsController.text,
    );
    final String rawKeepaliveText = _keepaliveController.text.trim();
    final int? parsedKeepalive = rawKeepaliveText.isEmpty
        ? null
        : int.tryParse(rawKeepaliveText);

    final String? nextPrivateKeyError =
        WireguardKeyValidator.tryNormalizeKeyBase64(effectivePrivateKey) == null
        ? localizations.errorWireguardInvalidPrivateKey
        : null;
    final String? nextAddressError =
        IpCidrValidator.tryParseCidrList(addresses) == null
        ? localizations.errorWireguardInvalidAddressCidr
        : null;
    final bool hasInvalidDns = dnsServers.any(
      (String entry) => IpCidrValidator.tryNormalizeIpAddress(entry) == null,
    );
    final String? nextDnsError = hasInvalidDns
        ? localizations.errorWireguardInvalidDnsAddress
        : null;
    final String? nextMtuError =
        parsedMtu == null ||
            parsedMtu < WireguardInterfaceConfig.minimumMtu ||
            parsedMtu > WireguardInterfaceConfig.maximumMtu
        ? localizations.errorWireguardInvalidMtu
        : null;

    String? nextPublicKeyError;
    if (WireguardKeyValidator.tryNormalizeKeyBase64(rawPublicKey) == null) {
      nextPublicKeyError = localizations.errorWireguardInvalidPublicKey;
    } else if (nextPrivateKeyError == null &&
        WireguardKeyValidator.doesPeerKeyCollideWithClientKey(
          clientPrivateKeyBase64: effectivePrivateKey,
          peerPublicKeyBase64: rawPublicKey,
        )) {
      nextPublicKeyError =
          localizations.errorWireguardDuplicateClientAndPeerKey;
    }

    final String? nextPresharedKeyError =
        rawPresharedKey.isNotEmpty &&
            WireguardKeyValidator.tryNormalizeKeyBase64(rawPresharedKey) == null
        ? localizations.errorWireguardInvalidPresharedKey
        : null;
    final String? nextEndpointError =
        WireguardProfileValidator.tryNormalizePeerEndpoint(rawEndpoint) == null
        ? localizations.errorWireguardInvalidEndpoint
        : null;
    final String? nextAllowedIpsError =
        IpCidrValidator.tryParseCidrList(allowedIps) == null
        ? localizations.errorWireguardInvalidAllowedIps
        : null;
    final String? nextKeepaliveError =
        rawKeepaliveText.isNotEmpty &&
            (parsedKeepalive == null ||
                parsedKeepalive < 0 ||
                parsedKeepalive >
                    WireguardPeerConfig.maximumPersistentKeepaliveSeconds)
        ? localizations.errorWireguardInvalidKeepalive
        : null;

    setState(() {
      _privateKeyError = nextPrivateKeyError;
      _addressError = nextAddressError;
      _dnsError = nextDnsError;
      _mtuError = nextMtuError;
      _publicKeyError = nextPublicKeyError;
      _presharedKeyError = nextPresharedKeyError;
      _endpointError = nextEndpointError;
      _allowedIpsError = nextAllowedIpsError;
      _keepaliveError = nextKeepaliveError;
    });

    if (nextPrivateKeyError != null ||
        nextAddressError != null ||
        nextDnsError != null ||
        nextMtuError != null ||
        nextPublicKeyError != null ||
        nextPresharedKeyError != null ||
        nextEndpointError != null ||
        nextAllowedIpsError != null ||
        nextKeepaliveError != null) {
      return;
    }

    final bool saved = await widget.onSave(
      profileName: _profileNameController.text.trim(),
      rawPrivateKey: rawPrivateKey,
      rawAddresses: addresses,
      rawDnsServers: dnsServers,
      mtu: parsedMtu!,
      rawPeerPublicKey: rawPublicKey,
      rawPresharedKey: rawPresharedKey.isEmpty ? null : rawPresharedKey,
      rawEndpoint: rawEndpoint,
      rawAllowedIps: allowedIps,
      persistentKeepaliveSeconds: parsedKeepalive,
    );
    if (saved && mounted) {
      _privateKeyController.clear();
      _presharedKeyController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool isEditMode = widget.existingProfile != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: isEditMode
              ? localizations.wireguardFormEditTitle
              : localizations.wireguardFormCreateTitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('wireguard_profile_name_field'),
          controller: _profileNameController,
          label: localizations.wireguardProfileNameLabel,
          hintText: localizations.wireguardProfileNameHint,
          prefixIcon: Icons.label_outline_rounded,
          textInputAction: TextInputAction.next,
          enabled: !widget.isSubmitting,
        ),
        const SizedBox(height: OpenfinSpacing.large),
        WireguardInterfaceFieldsSectionWidget(
          privateKeyController: _privateKeyController,
          addressController: _addressController,
          dnsController: _dnsController,
          mtuController: _mtuController,
          isEditMode: isEditMode,
          isSubmitting: widget.isSubmitting,
          privateKeyErrorText: _privateKeyError,
          addressErrorText: _addressError,
          dnsErrorText: _dnsError,
          mtuErrorText: _mtuError,
          onPrivateKeyChanged: (_) {
            if (_privateKeyError != null) {
              setState(() => _privateKeyError = null);
            }
          },
          onAddressChanged: (_) {
            if (_addressError != null) {
              setState(() => _addressError = null);
            }
          },
          onDnsChanged: (_) {
            if (_dnsError != null) {
              setState(() => _dnsError = null);
            }
          },
          onMtuChanged: (_) {
            if (_mtuError != null) {
              setState(() => _mtuError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.large),
        WireguardPeerFieldsSectionWidget(
          publicKeyController: _publicKeyController,
          presharedKeyController: _presharedKeyController,
          endpointController: _endpointController,
          allowedIpsController: _allowedIpsController,
          keepaliveController: _keepaliveController,
          hasStoredPresharedKey:
              widget.existingProfile?.peerConfig.hasPresharedKey ?? false,
          isSubmitting: widget.isSubmitting,
          publicKeyErrorText: _publicKeyError,
          presharedKeyErrorText: _presharedKeyError,
          endpointErrorText: _endpointError,
          allowedIpsErrorText: _allowedIpsError,
          keepaliveErrorText: _keepaliveError,
          onPublicKeyChanged: (_) {
            if (_publicKeyError != null) {
              setState(() => _publicKeyError = null);
            }
          },
          onPresharedKeyChanged: (_) {
            if (_presharedKeyError != null) {
              setState(() => _presharedKeyError = null);
            }
          },
          onEndpointChanged: (_) {
            if (_endpointError != null) {
              setState(() => _endpointError = null);
            }
          },
          onAllowedIpsChanged: (_) {
            if (_allowedIpsError != null) {
              setState(() => _allowedIpsError = null);
            }
          },
          onKeepaliveChanged: (_) {
            if (_keepaliveError != null) {
              setState(() => _keepaliveError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.large),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('wireguard_form_save_button'),
              label: widget.isSubmitting
                  ? localizations.wireguardConnectingVerifyingHandshakeLabel
                  : localizations.wireguardSaveAndConnectAction,
              icon: Icons.shield_rounded,
              onPressed: widget.isSubmitting
                  ? null
                  : () => _handleSubmit(localizations),
            ),
            GlassActionButtonWidget(
              key: const ValueKey<String>('wireguard_form_cancel_button'),
              label: localizations.wireguardCancelEditAction,
              variant: GlassButtonVariant.secondary,
              onPressed: widget.isSubmitting ? null : widget.onCancel,
            ),
          ],
        ),
      ],
    );
  }
}
