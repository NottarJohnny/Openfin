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

  /// Current persisted vault schema version.
  ///
  /// - Schema `1` (or omitted): legacy profiles written when [defaultMtu] was
  ///   `1420`. Automatically migrated once to `1280` when `mtu == 1420`.
  /// - Schema `2`: profiles written after RFC 8200 `1280` became the default;
  ///   any explicit `mtu` (including `1420`) is preserved verbatim.
  static const int currentSchemaVersion = 2;

  /// Legacy v1 default MTU value migrated once to `1280` on upgrade.
  static const int legacyDefaultMtu = 1420;

  static const String _schemaVersionField = 'schemaVersion';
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

  /// Serializes normalized [profile] into a schema-v2 JSON string for
  /// `SecureKeyValueStore`.
  String encodeToJson(WireguardTunnelProfile profile) {
    return jsonEncode(<String, Object?>{
      _schemaVersionField: currentSchemaVersion,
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
    final ObjectResult<
      ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
    >
    decodedResult = decodeFromJsonWithMigrationStatus(rawPayload, actionType);
    if (decodedResult.isFailure || decodedResult.data == null) {
      return ObjectResult<WireguardTunnelProfile?>.failure(
        actionType: actionType,
        status: decodedResult.status,
        error:
            decodedResult.error ??
            const OpenfinError(
              code: OpenfinErrorCodes.secureCredentialsCorrupted,
              localizationKey:
                  OpenfinErrorLocalizationKeys.secureCredentialsCorrupted,
              technicalMessage:
                  'Stored WireGuard profile could not be decoded.',
            ),
      );
    }
    return ObjectResult<WireguardTunnelProfile?>.success(
      actionType: actionType,
      data: decodedResult.data!.profile,
    );
  }

  /// Decodes and validates a stored WireGuard profile JSON [rawPayload],
  /// returning both the normalized profile and whether a one-time v1 -> v2
  /// legacy MTU migration (`1420 -> 1280`) was applied.
  ObjectResult<({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})>
  decodeFromJsonWithMigrationStatus(
    String rawPayload,
    ResultActionType actionType,
  ) {
    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?>) {
        return _buildCorruptedMigrationResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload is not a JSON object.',
        );
      }

      final Object? schemaVersionRaw = decodedJson[_schemaVersionField];
      if (schemaVersionRaw != null && schemaVersionRaw is! int) {
        return _buildCorruptedMigrationResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload contains a non-integer '
              'schemaVersion field.',
        );
      }
      final int schemaVersion = (schemaVersionRaw as int?) ?? 1;

      final Object? profileNameRaw = decodedJson[_profileNameField];
      final Object? interfaceRaw = decodedJson[_interfaceField];
      final Object? peerRaw = decodedJson[_peerField];

      if (profileNameRaw is! String ||
          interfaceRaw is! Map<Object?, Object?> ||
          peerRaw is! Map<Object?, Object?>) {
        return _buildCorruptedMigrationResult(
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
      final Object mtuRaw =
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
        return _buildCorruptedMigrationResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile payload failed field type validation.',
        );
      }

      // WHY: Legacy schema v1 profiles persisted the old 1420 default MTU,
      // which causes PMTU blackholes on residential PPPoE / Freebox 4rd /
      // DS-Lite Wi-Fi links. Migrate v1 profiles carrying 1420 once to 1280
      // while leaving legacy custom MTUs (e.g., 1360) and explicit v2 1420
      // overrides completely untouched.
      final bool didMigrateLegacyMtu =
          schemaVersion < currentSchemaVersion && mtuRaw == legacyDefaultMtu;
      final int effectiveMtu = didMigrateLegacyMtu
          ? WireguardInterfaceConfig.defaultMtu
          : mtuRaw;

      final WireguardTunnelProfile candidate = WireguardTunnelProfile(
        profileName: profileNameRaw,
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: privateKeyRaw,
          addresses: addresses,
          dnsServers: dnsServers,
          mtu: effectiveMtu,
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
        return _buildCorruptedMigrationResult(
          actionType: actionType,
          technicalMessage:
              'Stored WireGuard profile failed schema validation '
              '(${validationResult.error?.code ?? 'unknown'}).',
        );
      }

      return ObjectResult<
        ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
      >.success(
        actionType: actionType,
        data: (profile: normalized, didMigrateLegacyMtu: didMigrateLegacyMtu),
      );
    } on Object catch (caughtError, stackTrace) {
      return _buildCorruptedMigrationResult(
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

  static ObjectResult<
    ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
  >
  _buildCorruptedMigrationResult({
    required ResultActionType actionType,
    required String technicalMessage,
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return ObjectResult<
      ({WireguardTunnelProfile profile, bool didMigrateLegacyMtu})
    >.failure(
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
