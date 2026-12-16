import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_secure_storage_keys.dart';
import '../../../domain/models/network/wireguard_tunnel_profile.dart';
import '../../../domain/requests/network/clear_wireguard_profile_request.dart';
import '../../../domain/requests/network/get_wireguard_profile_request.dart';
import '../../../domain/requests/network/save_wireguard_profile_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/network/wireguard_profile_vault_service.dart';
import '../../../domain/services/storage/secure_key_value_store.dart';
import '../../mappers/wireguard_tunnel_profile_mapper.dart';

/// Pure-Dart [WireguardProfileVaultService] backed exclusively by
/// [SecureKeyValueStore].
///
/// Enforces three security invariants (`ADR-0013`):
/// 1. **Atomic pre-write validation** via [WireguardTunnelProfileMapper] so
///    invalid keys, CIDRs, MTUs, or endpoints return `ResultStatus.validationError`
///    without overwriting an existing encrypted profile.
/// 2. **Unconfigured vs. corrupted distinction**: `null` reads return
///    `ObjectResult.success(data: null)`, whereas malformed JSON returns
///    `secureCredentialsCorrupted` with redacted `cause` metadata.
/// 3. **Zero cleartext fallback**: `PrivateKey` and `PresharedKey` never touch
///    `LocalKeyValueStore` or plaintext disk files.
final class EncryptedWireguardProfileVaultService
    implements WireguardProfileVaultService {
  /// Creates an [EncryptedWireguardProfileVaultService] backed by
  /// [secureKeyValueStore].
  const EncryptedWireguardProfileVaultService({
    required SecureKeyValueStore secureKeyValueStore,
    this.storageKey = OpenfinSecureStorageKeys.wireguardTunnelProfile,
  }) : _secureKeyValueStore = secureKeyValueStore;

  static const WireguardTunnelProfileMapper _mapper =
      WireguardTunnelProfileMapper();

  final SecureKeyValueStore _secureKeyValueStore;

  /// Encrypted storage key storing the serialized WireGuard profile JSON.
  final String storageKey;

  @override
  Future<ObjectResult<WireguardTunnelProfile?>> getProfile(
    GetWireguardProfileRequest request,
  ) async {
    final String? rawPayload;
    try {
      rawPayload = await _secureKeyValueStore.readSecret(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardTunnelProfile?>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageReadFailed,
          localizationKey: OpenfinErrorLocalizationKeys.secureStorageReadFailed,
          technicalMessage:
              'Failed to read encrypted WireGuard profile from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null) {
      return ObjectResult<WireguardTunnelProfile?>.success(
        actionType: request.actionType,
        data: null,
      );
    }

    return _mapper.decodeFromJson(rawPayload, request.actionType);
  }

  @override
  Future<ObjectResult<WireguardTunnelProfile>> saveProfile(
    SaveWireguardProfileRequest request,
  ) async {
    final ObjectResult<WireguardTunnelProfile> validationResult = _mapper
        .validateAndNormalize(request.profile, request.actionType);
    final WireguardTunnelProfile? normalizedProfile = validationResult.data;
    if (validationResult.isFailure || normalizedProfile == null) {
      return validationResult;
    }

    try {
      await _secureKeyValueStore.writeSecret(
        storageKey,
        _mapper.encodeToJson(normalizedProfile),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<WireguardTunnelProfile>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to write encrypted WireGuard profile to '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<WireguardTunnelProfile>.success(
      actionType: request.actionType,
      data: normalizedProfile,
    );
  }

  @override
  Future<ActionResult> clearProfile(
    ClearWireguardProfileRequest request,
  ) async {
    try {
      await _secureKeyValueStore.deleteSecret(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to delete encrypted WireGuard profile from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ActionResult.success(actionType: request.actionType);
  }
}
