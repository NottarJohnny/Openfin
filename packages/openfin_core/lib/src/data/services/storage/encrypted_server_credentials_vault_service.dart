import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_secure_storage_keys.dart';
import '../../../domain/models/credentials/jellyfin_session_credentials.dart';
import '../../../domain/models/credentials/seerr_session_credentials.dart';
import '../../../domain/models/network/ip_cidr_block.dart';
import '../../../domain/models/network/wireguard_tunnel_profile.dart';
import '../../../domain/requests/credentials/clear_jellyfin_credentials_request.dart';
import '../../../domain/requests/credentials/clear_seerr_credentials_request.dart';
import '../../../domain/requests/credentials/get_jellyfin_credentials_request.dart';
import '../../../domain/requests/credentials/get_seerr_credentials_request.dart';
import '../../../domain/requests/credentials/save_jellyfin_credentials_request.dart';
import '../../../domain/requests/credentials/save_seerr_credentials_request.dart';
import '../../../domain/results/action_result.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/results/result_action_type.dart';
import '../../../domain/results/result_status.dart';
import '../../../domain/services/storage/secure_key_value_store.dart';
import '../../../domain/services/storage/server_credentials_vault_service.dart';
import '../../mappers/jellyfin_session_credentials_mapper.dart';
import '../../mappers/seerr_session_credentials_mapper.dart';
import '../../mappers/wireguard_tunnel_profile_mapper.dart';

/// Pure-Dart [ServerCredentialsVaultService] backed exclusively by
/// [SecureKeyValueStore].
///
/// Enforces three security invariants across Jellyfin and Seerr vaults:
/// 1. **Atomic pre-write validation** before [SecureKeyValueStore.writeSecret]
///    so invalid inputs return `validationError` without overwriting secrets.
/// 2. **Unconfigured vs. corrupted distinction**: `null` reads return
///    `ObjectResult.success(data: null)`, whereas invalid JSON returns
///    `secureCredentialsCorrupted` isolated to that integration.
/// 3. **Zero cleartext fallback & redacted diagnostics** on keyring/JSON errors.
final class EncryptedServerCredentialsVaultService
    implements ServerCredentialsVaultService {
  /// Creates an [EncryptedServerCredentialsVaultService] backed by
  /// [secureKeyValueStore].
  EncryptedServerCredentialsVaultService({
    required SecureKeyValueStore secureKeyValueStore,
    this.jellyfinStorageKey =
        OpenfinSecureStorageKeys.jellyfinSessionCredentials,
    this.seerrStorageKey = OpenfinSecureStorageKeys.seerrSessionCredentials,
    this.wireguardProfileStorageKey =
        OpenfinSecureStorageKeys.wireguardTunnelProfile,
  }) : _secureKeyValueStore = secureKeyValueStore;

  /// Integration label used in Jellyfin keyring failure diagnostics.
  static const String _jellyfinLabel = 'Jellyfin';

  /// Integration label used in Seerr keyring failure diagnostics.
  static const String _seerrLabel = 'Seerr';

  /// Internal mapper validating, encoding, and decoding Jellyfin credentials.
  static const JellyfinSessionCredentialsMapper _jellyfinMapper =
      JellyfinSessionCredentialsMapper();

  /// Internal mapper validating, encoding, and decoding Seerr credentials.
  static const SeerrSessionCredentialsMapper _seerrMapper =
      SeerrSessionCredentialsMapper();

  /// Internal mapper decoding any stored WireGuard profile so pre-write VPN URL
  /// validation honors explicit non-wildcard `[Peer] AllowedIPs` subnets.
  static const WireguardTunnelProfileMapper _wireguardProfileMapper =
      WireguardTunnelProfileMapper();

  /// Encrypted OS-keyring backed storage used for every secret read/write.
  final SecureKeyValueStore _secureKeyValueStore;

  /// Encrypted storage key storing serialized Jellyfin session credentials.
  final String jellyfinStorageKey;

  /// Encrypted storage key storing serialized Seerr session credentials.
  final String seerrStorageKey;

  /// Encrypted storage key storing the optional serialized WireGuard profile.
  final String wireguardProfileStorageKey;

  // WHY: Repeated vault reads during startup hydration, origin allowlist
  // seeding, and session validation otherwise trigger redundant OS keyring
  // IPC and AES-GCM decryption. Per-integration read-through caches are
  // invalidated deterministically on save/clear while keeping failure reads
  // uncached so corrupted/locked keyrings recover immediately once fixed.
  bool _hasCachedJellyfinCredentials = false;
  JellyfinSessionCredentials? _cachedJellyfinCredentials;

  bool _hasCachedSeerrCredentials = false;
  SeerrSessionCredentials? _cachedSeerrCredentials;

  /// Reads and schema-validates persisted Jellyfin session credentials.
  @override
  Future<ObjectResult<JellyfinSessionCredentials?>> getJellyfinCredentials(
    GetJellyfinCredentialsRequest request,
  ) async {
    if (_hasCachedJellyfinCredentials) {
      return ObjectResult<JellyfinSessionCredentials?>.success(
        actionType: request.actionType,
        data: _cachedJellyfinCredentials,
      );
    }
    final ObjectResult<JellyfinSessionCredentials?> readResult =
        await _readCredentials<JellyfinSessionCredentials>(
          storageKey: jellyfinStorageKey,
          integrationLabel: _jellyfinLabel,
          actionType: request.actionType,
          decodePayload: _jellyfinMapper.decodeFromJson,
        );
    if (readResult.isSuccess) {
      _hasCachedJellyfinCredentials = true;
      _cachedJellyfinCredentials = readResult.data;
    }
    return readResult;
  }

  /// Validates, normalizes, and encrypts Jellyfin session credentials.
  @override
  Future<ObjectResult<JellyfinSessionCredentials>> saveJellyfinCredentials(
    SaveJellyfinCredentialsRequest request,
  ) async {
    final ObjectResult<JellyfinSessionCredentials> saveResult =
        await _saveCredentials<JellyfinSessionCredentials>(
          storageKey: jellyfinStorageKey,
          integrationLabel: _jellyfinLabel,
          actionType: request.actionType,
          candidate: request.credentials,
          validateAndNormalize: _jellyfinMapper.validateAndNormalize,
          encodePayload: _jellyfinMapper.encodeToJson,
        );
    if (saveResult.isSuccess) {
      _hasCachedJellyfinCredentials = true;
      _cachedJellyfinCredentials = saveResult.data;
    } else if (saveResult.status != ResultStatus.validationError) {
      _hasCachedJellyfinCredentials = false;
      _cachedJellyfinCredentials = null;
    }
    return saveResult;
  }

  /// Deletes persisted Jellyfin session credentials without touching Seerr.
  @override
  Future<ActionResult> clearJellyfinCredentials(
    ClearJellyfinCredentialsRequest request,
  ) async {
    final ActionResult clearResult = await _clearCredentials(
      storageKey: jellyfinStorageKey,
      integrationLabel: _jellyfinLabel,
      actionType: request.actionType,
    );
    if (clearResult.isSuccess) {
      _hasCachedJellyfinCredentials = true;
      _cachedJellyfinCredentials = null;
    } else {
      _hasCachedJellyfinCredentials = false;
      _cachedJellyfinCredentials = null;
    }
    return clearResult;
  }

  /// Reads and schema-validates persisted Seerr session credentials.
  @override
  Future<ObjectResult<SeerrSessionCredentials?>> getSeerrCredentials(
    GetSeerrCredentialsRequest request,
  ) async {
    if (_hasCachedSeerrCredentials) {
      return ObjectResult<SeerrSessionCredentials?>.success(
        actionType: request.actionType,
        data: _cachedSeerrCredentials,
      );
    }
    final ObjectResult<SeerrSessionCredentials?> readResult =
        await _readCredentials<SeerrSessionCredentials>(
          storageKey: seerrStorageKey,
          integrationLabel: _seerrLabel,
          actionType: request.actionType,
          decodePayload: _seerrMapper.decodeFromJson,
        );
    if (readResult.isSuccess) {
      _hasCachedSeerrCredentials = true;
      _cachedSeerrCredentials = readResult.data;
    }
    return readResult;
  }

  /// Validates, normalizes, and encrypts Seerr session credentials.
  @override
  Future<ObjectResult<SeerrSessionCredentials>> saveSeerrCredentials(
    SaveSeerrCredentialsRequest request,
  ) async {
    final ObjectResult<SeerrSessionCredentials> saveResult =
        await _saveCredentials<SeerrSessionCredentials>(
          storageKey: seerrStorageKey,
          integrationLabel: _seerrLabel,
          actionType: request.actionType,
          candidate: request.credentials,
          validateAndNormalize: _seerrMapper.validateAndNormalize,
          encodePayload: _seerrMapper.encodeToJson,
        );
    if (saveResult.isSuccess) {
      _hasCachedSeerrCredentials = true;
      _cachedSeerrCredentials = saveResult.data;
    } else if (saveResult.status != ResultStatus.validationError) {
      _hasCachedSeerrCredentials = false;
      _cachedSeerrCredentials = null;
    }
    return saveResult;
  }

  /// Deletes persisted Seerr session credentials without touching Jellyfin.
  @override
  Future<ActionResult> clearSeerrCredentials(
    ClearSeerrCredentialsRequest request,
  ) async {
    final ActionResult clearResult = await _clearCredentials(
      storageKey: seerrStorageKey,
      integrationLabel: _seerrLabel,
      actionType: request.actionType,
    );
    if (clearResult.isSuccess) {
      _hasCachedSeerrCredentials = true;
      _cachedSeerrCredentials = null;
    } else {
      _hasCachedSeerrCredentials = false;
      _cachedSeerrCredentials = null;
    }
    return clearResult;
  }

  /// Reads raw secret JSON from [storageKey] and delegates schema decoding to
  /// [decodePayload], keeping `null` (unconfigured) distinct from corruption.
  Future<ObjectResult<T?>> _readCredentials<T>({
    required String storageKey,
    required String integrationLabel,
    required ResultActionType actionType,
    required ObjectResult<T?> Function(String, ResultActionType) decodePayload,
  }) async {
    final String? rawPayload;
    try {
      rawPayload = await _secureKeyValueStore.readSecret(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<T?>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageReadFailed,
          localizationKey: OpenfinErrorLocalizationKeys.secureStorageReadFailed,
          technicalMessage:
              'Failed to read $integrationLabel session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null) {
      return ObjectResult<T?>.success(actionType: actionType, data: null);
    }

    return decodePayload(rawPayload, actionType);
  }

  /// Validates and normalizes [candidate] prior to writing encrypted JSON to
  /// [storageKey], guaranteeing failed validations never overwrite prior state.
  Future<ObjectResult<T>> _saveCredentials<T>({
    required String storageKey,
    required String integrationLabel,
    required ResultActionType actionType,
    required T candidate,
    required ObjectResult<T> Function(
      T,
      ResultActionType, {
      Iterable<IpCidrBlock> allowedIpBlocks,
    })
    validateAndNormalize,
    required String Function(T) encodePayload,
  }) async {
    final List<IpCidrBlock> allowedIpBlocks =
        await _readStoredWireguardAllowedIpBlocks();
    final ObjectResult<T> validationResult = validateAndNormalize(
      candidate,
      actionType,
      allowedIpBlocks: allowedIpBlocks,
    );
    final T? normalizedCredentials = validationResult.data;
    if (validationResult.isFailure || normalizedCredentials == null) {
      return validationResult;
    }

    try {
      await _secureKeyValueStore.writeSecret(
        storageKey,
        encodePayload(normalizedCredentials),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<T>.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to write encrypted $integrationLabel session credentials '
              'to SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<T>.success(
      actionType: actionType,
      data: normalizedCredentials,
    );
  }

  /// Deletes the secret stored under [storageKey] from [SecureKeyValueStore]
  /// without affecting any sibling integration key.
  Future<ActionResult> _clearCredentials({
    required String storageKey,
    required String integrationLabel,
    required ResultActionType actionType,
  }) async {
    try {
      await _secureKeyValueStore.deleteSecret(storageKey);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to clear $integrationLabel session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ActionResult.success(actionType: actionType);
  }

  /// Best-effort read of the stored WireGuard profile's `[Peer] AllowedIPs`
  /// blocks so non-wildcard split-tunnel VPN server URLs pass pre-write checks.
  ///
  /// **WHY**: An absent, locked, or corrupted WireGuard profile must never
  /// block saving standard HTTPS or RFC 1918 / CGNAT / ULA credentials, so
  /// failures degrade safely to an empty `AllowedIPs` list.
  Future<List<IpCidrBlock>> _readStoredWireguardAllowedIpBlocks() async {
    try {
      final String? rawProfileJson = await _secureKeyValueStore.readSecret(
        wireguardProfileStorageKey,
      );
      if (rawProfileJson == null || rawProfileJson.trim().isEmpty) {
        return const <IpCidrBlock>[];
      }
      final ObjectResult<WireguardTunnelProfile?> decodedProfileResult =
          _wireguardProfileMapper.decodeFromJson(
            rawProfileJson,
            ResultActionType.fetch,
          );
      return decodedProfileResult.data?.parsedAllowedIpBlocks ??
          const <IpCidrBlock>[];
    } on Object {
      return const <IpCidrBlock>[];
    }
  }
}
