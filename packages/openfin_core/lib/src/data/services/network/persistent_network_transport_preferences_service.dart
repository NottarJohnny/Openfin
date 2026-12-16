import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_secure_storage_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/models/network/network_transport_mode.dart';
import '../../../domain/requests/network/get_network_transport_mode_request.dart';
import '../../../domain/requests/network/set_network_transport_mode_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/network/network_transport_preferences_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';
import '../../../domain/services/storage/secure_key_value_store.dart';

/// Persistent pure-Dart implementation of [NetworkTransportPreferencesService]
/// backed by [LocalKeyValueStore] with fail-closed vault verification via
/// [SecureKeyValueStore].
///
/// ### Fail-Closed Corruption Recovery (`ADR-0013`)
/// Unlike purely cosmetic UI preferences (which always recover to defaults),
/// if [LocalKeyValueStore] is unreadable or contains a corrupted value for
/// [storageKey], this service inspects [SecureKeyValueStore] for an existing
/// encrypted WireGuard profile:
/// - If a WireGuard profile exists (or the OS keyring is locked and throws),
///   Openfin **fails closed to [NetworkTransportMode.vpn]** so private server
///   credentials can never accidentally leak onto direct Web sockets on cold
///   start.
/// - Only when the vault confirms no WireGuard profile is configured does
///   recovery fall back to [NetworkTransportMode.web].
final class PersistentNetworkTransportPreferencesService
    implements NetworkTransportPreferencesService {
  /// Creates a [PersistentNetworkTransportPreferencesService].
  const PersistentNetworkTransportPreferencesService({
    required LocalKeyValueStore keyValueStore,
    SecureKeyValueStore? secureKeyValueStore,
    this.storageKey = OpenfinStorageKeys.networkTransportMode,
    this.wireguardVaultStorageKey =
        OpenfinSecureStorageKeys.wireguardTunnelProfile,
  }) : _keyValueStore = keyValueStore,
       _secureKeyValueStore = secureKeyValueStore;

  final LocalKeyValueStore _keyValueStore;
  final SecureKeyValueStore? _secureKeyValueStore;

  /// Storage key persisting the active [NetworkTransportMode.storageValue].
  final String storageKey;

  /// Encrypted storage key checked during corrupted-preference recovery.
  final String wireguardVaultStorageKey;

  @override
  Future<ObjectResult<NetworkTransportMode>> getTransportMode(
    GetNetworkTransportModeRequest request,
  ) async {
    String? rawValue;
    try {
      rawValue = await _keyValueStore.readString(storageKey);
    } on Object catch (caughtError, stackTrace) {
      final NetworkTransportMode recoveredMode =
          await _resolveFailClosedRecoveryMode();
      return ObjectResult<NetworkTransportMode>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: recoveredMode,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted network transport mode; recovered '
              'fail-closed to ${recoveredMode.storageValue}.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawValue == null || rawValue.trim().isEmpty) {
      return ObjectResult<NetworkTransportMode>.success(
        actionType: request.actionType,
        data: NetworkTransportMode.web,
      );
    }

    final NetworkTransportMode? parsedMode =
        NetworkTransportMode.tryFromStorageValue(rawValue);
    if (parsedMode == null) {
      final NetworkTransportMode recoveredMode =
          await _resolveFailClosedRecoveryMode();
      return ObjectResult<NetworkTransportMode>.success(
        actionType: request.actionType,
        status: ResultStatus.partialSuccess,
        data: recoveredMode,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Unrecognized persisted network transport mode "$rawValue"; '
              'recovered fail-closed to ${recoveredMode.storageValue}.',
        ),
      );
    }

    return ObjectResult<NetworkTransportMode>.success(
      actionType: request.actionType,
      data: parsedMode,
    );
  }

  @override
  Future<ObjectResult<NetworkTransportMode>> setTransportMode(
    SetNetworkTransportModeRequest request,
  ) async {
    try {
      await _keyValueStore.writeString(storageKey, request.mode.storageValue);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<NetworkTransportMode>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist network transport mode '
              '"${request.mode.storageValue}".',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<NetworkTransportMode>.success(
      actionType: request.actionType,
      data: request.mode,
    );
  }

  /// Determines whether corrupted local preference storage must fail closed to
  /// [NetworkTransportMode.vpn] based on WireGuard profile presence in
  /// [SecureKeyValueStore].
  Future<NetworkTransportMode> _resolveFailClosedRecoveryMode() async {
    final SecureKeyValueStore? secureStore = _secureKeyValueStore;
    if (secureStore == null) {
      return NetworkTransportMode.web;
    }

    try {
      final String? storedProfileSecret = await secureStore.readSecret(
        wireguardVaultStorageKey,
      );
      if (storedProfileSecret != null &&
          storedProfileSecret.trim().isNotEmpty) {
        return NetworkTransportMode.vpn;
      }
      return NetworkTransportMode.web;
    } on Object {
      // WHY: If the OS keyring is locked or throws while local preferences are
      // simultaneously corrupted, we cannot prove no VPN profile exists, so we
      // fail closed to VPN mode to prevent accidental cleartext/direct egress.
      return NetworkTransportMode.vpn;
    }
  }
}
