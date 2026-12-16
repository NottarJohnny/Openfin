import 'dart:convert';

import '../../domain/constants/openfin_error_codes.dart';
import '../../domain/constants/openfin_error_localization_keys.dart';
import '../../domain/models/network/wireguard_interface_config.dart';
import '../../domain/models/network/wireguard_peer_config.dart';
import '../../domain/models/network/wireguard_profile_validator.dart';
import '../../domain/models/network/wireguard_tunnel_profile.dart';
import '../../domain/results/object_result.dart';
import '../../domain/results/openfin_error.dart';
import '../../domain/results/result_action_type.dart';

/// Internal data-layer mapper that validates, normalizes, JSON-encodes, and
/// schema-decodes encrypted [WireguardTunnelProfile] vault records.
///
/// ### Security Invariant
/// - When JSON decoding fails, only `caughtError.runtimeType` is attached to
///   [OpenfinError.cause] because [FormatException] messages embed raw slices of
///   the payload that could expose `PrivateKey` or `PresharedKey` material.
final class WireguardTunnelProfileMapper {
  /// Creates a stateless [WireguardTunnelProfileMapper].
  const WireguardTunnelProfileMapper();

  static const String _profileNameField = 'profileName';
  static const String _interfaceField = 'interface';
  static const String _privateKeyField = 'privateKey';
  static const String _addressesField = 'addresses';
  static const String _dnsServersField = 'dnsServers';
  static const String _mtuField = 'mtu';

  static const String _peerField = 'peer';
  static const String _publicKeyField = 'publicKey';
  static const String _presharedKeyField = 'presharedKey';
  static const String _endpointField = 'endpoint';
  static const String _allowedIpsField = 'allowedIps';
  static const String _persistentKeepaliveField = 'persistentKeepaliveSeconds';

  /// Pre-validates and normalizes [candidate] before encrypted vault writes.
  ObjectResult<WireguardTunnelProfile> validateAndNormalize(
    WireguardTunnelProfile candidate,
    ResultActionType actionType,
  ) {
    return WireguardProfileValidator.validateAndNormalize(
      candidate,
      actionType: actionType,
    );
  }

  /// Serializes normalized [profile] into a JSON string for `SecureKeyValueStore`.
  String encodeToJson(WireguardTunnelProfile profile) {
    return jsonEncode(<String, Object?>{
      _profileNameField: profile.profileName,
      _interfaceField: <String, Object?>{
        _privateKeyField: profile.interfaceConfig.privateKey,
        _addressesField: profile.interfaceConfig.addresses,
        _dnsServersField: profile.interfaceConfig.dnsServers,
        _mtuField: profile.interfaceConfig.mtu,
      },
      _peerField: <String, Object?>{
        _publicKeyField: profile.peerConfig.publicKey,
        if (profile.peerConfig.presharedKey != null)
          _presharedKeyField: profile.peerConfig.presharedKey,
        _endpointField: profile.peerConfig.endpoint,
        _allowedIpsField: profile.peerConfig.allowedIps,
        if (profile.peerConfig.persistentKeepaliveSeconds != null)
          _persistentKeepaliveField:
              profile.peerConfig.persistentKeepaliveSeconds,
      },
    });
  }

  /// Decodes and validates a stored WireGuard profile JSON [rawPayload].
  ObjectResult<WireguardTunnelProfile?> decodeFromJson(
    String rawPayload,
    ResultActionType actionType,
  ) {
    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload is not a JSON object.',
        );
      }

      final Object? profileNameRaw = decodedJson[_profileNameField];
      final Object? interfaceRaw = decodedJson[_interfaceField];
      final Object? peerRaw = decodedJson[_peerField];

      if (profileNameRaw is! String ||
          interfaceRaw is! Map<Object?, Object?> ||
          peerRaw is! Map<Object?, Object?>) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload is missing required '
              'profileName, interface, or peer blocks.',
        );
      }

      final Object? privateKeyRaw = interfaceRaw[_privateKeyField];
      final List<String>? addresses = _tryReadStringList(
        interfaceRaw[_addressesField],
      );
      final List<String>? dnsServers = interfaceRaw[_dnsServersField] == null
          ? const <String>[]
          : _tryReadStringList(interfaceRaw[_dnsServersField]);
      final Object? mtuRaw =
          interfaceRaw[_mtuField] ?? WireguardInterfaceConfig.defaultMtu;

      final Object? publicKeyRaw = peerRaw[_publicKeyField];
      final Object? presharedKeyRaw = peerRaw[_presharedKeyField];
      final Object? endpointRaw = peerRaw[_endpointField];
      final List<String>? allowedIps = _tryReadStringList(
        peerRaw[_allowedIpsField],
      );
      final Object? keepaliveRaw = peerRaw[_persistentKeepaliveField];

      if (privateKeyRaw is! String ||
          addresses == null ||
          dnsServers == null ||
          mtuRaw is! int ||
          publicKeyRaw is! String ||
          (presharedKeyRaw != null && presharedKeyRaw is! String) ||
          endpointRaw is! String ||
          allowedIps == null ||
          (keepaliveRaw != null && keepaliveRaw is! int)) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload failed field type validation.',
        );
      }

      final WireguardTunnelProfile candidate = WireguardTunnelProfile(
        profileName: profileNameRaw,
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: privateKeyRaw,
          addresses: addresses,
          dnsServers: dnsServers,
          mtu: mtuRaw,
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: publicKeyRaw,
          presharedKey: presharedKeyRaw as String?,
          endpoint: endpointRaw,
          allowedIps: allowedIps,
          persistentKeepaliveSeconds: keepaliveRaw as int?,
        ),
      );

      final ObjectResult<WireguardTunnelProfile> validationResult =
          WireguardProfileValidator.validateAndNormalize(
            candidate,
            actionType: actionType,
          );
      final WireguardTunnelProfile? normalized = validationResult.data;
      if (validationResult.isFailure || normalized == null) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile failed schema validation '
              '(${validationResult.error?.code ?? 'unknown'}).',
        );
      }

      return ObjectResult<WireguardTunnelProfile?>.success(
        actionType: actionType,
        data: normalized,
      );
    } on Object catch (caughtError, stackTrace) {
      return _buildCorruptedResult(
        actionType: actionType,
        technicalMessage: 'Stored WireGuard profile JSON could not be decoded.',
        cause: caughtError.runtimeType,
        stackTrace: stackTrace,
      );
    }
  }

  static List<String>? _tryReadStringList(Object? rawList) {
    if (rawList is! List<Object?>) {
      return null;
    }
    final List<String> items = <String>[];
    for (final Object? element in rawList) {
      if (element is! String) {
        return null;
      }
      items.add(element);
    }
    return items;
  }

  static ObjectResult<WireguardTunnelProfile?> _buildCorruptedResult({
    required ResultActionType actionType,
    required String technicalMessage,
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return ObjectResult<WireguardTunnelProfile?>.failure(
      actionType: actionType,
      error: OpenfinError(
        code: OpenfinErrorCodes.secureCredentialsCorrupted,
        localizationKey:
            OpenfinErrorLocalizationKeys.secureCredentialsCorrupted,
        technicalMessage: technicalMessage,
        cause: cause,
        stackTrace: stackTrace,
      ),
    );
  }
}
