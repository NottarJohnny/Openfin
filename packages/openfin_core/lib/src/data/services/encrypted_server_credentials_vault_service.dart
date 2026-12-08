import 'dart:convert';

import '../../domain/constants/openfin_error_codes.dart';
import '../../domain/constants/openfin_error_localization_keys.dart';
import '../../domain/constants/openfin_secure_storage_keys.dart';
import '../../domain/models/jellyfin_session_credentials.dart';
import '../../domain/models/openfin_server_url_validator.dart';
import '../../domain/models/seerr_auth_mode.dart';
import '../../domain/models/seerr_session_credentials.dart';
import '../../domain/requests/clear_jellyfin_credentials_request.dart';
import '../../domain/requests/clear_seerr_credentials_request.dart';
import '../../domain/requests/get_jellyfin_credentials_request.dart';
import '../../domain/requests/get_seerr_credentials_request.dart';
import '../../domain/requests/save_jellyfin_credentials_request.dart';
import '../../domain/requests/save_seerr_credentials_request.dart';
import '../../domain/results/action_result.dart';
import '../../domain/results/object_result.dart';
import '../../domain/results/openfin_error.dart';
import '../../domain/results/result_action_type.dart';
import '../../domain/results/result_status.dart';
import '../../domain/services/secure_key_value_store.dart';
import '../../domain/services/server_credentials_vault_service.dart';

/// Pure-Dart implementation of [ServerCredentialsVaultService] backed
/// exclusively by [SecureKeyValueStore].
///
/// ### Architectural & Security Invariants
/// 1. **Atomic Pre-Write Validation**: URL and required field checks execute
///    before calling [SecureKeyValueStore.writeSecret] so invalid requests
///    return `ResultStatus.validationError` and preserve any previously saved
///    valid credentials untouched.
/// 2. **Unconfigured vs. Corrupted Distinction**: A `null` read from
///    [SecureKeyValueStore] means the integration has not been configured yet
///    (`ObjectResult.success(data: null)`), whereas non-null malformed or
///    schema-invalid JSON returns `OpenfinErrorCodes.secureCredentialsCorrupted`
///    isolated strictly to that integration.
/// 3. **Zero Cleartext Fallback & Redacted Diagnostics**: OS keyring failures
///    never fall back to `LocalKeyValueStore`, and diagnostic error messages
///    never include raw stored payloads or secret tokens.
final class EncryptedServerCredentialsVaultService
    implements ServerCredentialsVaultService {
  /// Creates an [EncryptedServerCredentialsVaultService] backed by
  /// [secureKeyValueStore].
  const EncryptedServerCredentialsVaultService({
    required SecureKeyValueStore secureKeyValueStore,
    this.jellyfinStorageKey =
        OpenfinSecureStorageKeys.jellyfinSessionCredentials,
    this.seerrStorageKey = OpenfinSecureStorageKeys.seerrSessionCredentials,
  }) : _secureKeyValueStore = secureKeyValueStore;

  /// JSON field holding the canonical server base URL (both integrations).
  static const String _serverUrlField = 'serverUrl';

  /// JSON field holding the Jellyfin server identifier.
  static const String _serverIdField = 'serverId';

  /// JSON field holding the authenticated user identifier (both integrations).
  static const String _userIdField = 'userId';

  /// JSON field holding the Jellyfin client device identifier.
  static const String _deviceIdField = 'deviceId';

  /// JSON field holding the display username (both integrations).
  static const String _usernameField = 'username';

  /// JSON field holding the Jellyfin access token.
  static const String _accessTokenField = 'accessToken';

  /// JSON field holding the Seerr authentication mode storage value.
  static const String _authModeField = 'authMode';

  /// JSON field holding the opaque Seerr session credential.
  static const String _sessionCredentialField = 'sessionCredential';

  /// JSON field that must never exist in a persisted payload: raw passwords
  /// are never stored, so a payload carrying one is treated as corrupted.
  static const String _forbiddenPasswordField = 'password';

  /// Encrypted OS-keyring backed storage used for every secret read/write.
  final SecureKeyValueStore _secureKeyValueStore;

  /// Encrypted storage key storing serialized Jellyfin session credentials.
  final String jellyfinStorageKey;

  /// Encrypted storage key storing serialized Seerr session credentials.
  final String seerrStorageKey;

  @override
  Future<ObjectResult<JellyfinSessionCredentials?>> getJellyfinCredentials(
    GetJellyfinCredentialsRequest request,
  ) async {
    final String? rawPayload;
    try {
      rawPayload = await _secureKeyValueStore.readSecret(jellyfinStorageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<JellyfinSessionCredentials?>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageReadFailed,
          localizationKey: OpenfinErrorLocalizationKeys.secureStorageReadFailed,
          technicalMessage:
              'Failed to read Jellyfin session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null) {
      return ObjectResult<JellyfinSessionCredentials?>.success(
        actionType: request.actionType,
        data: null,
      );
    }

    return _decodeJellyfinPayload(
      rawPayload: rawPayload,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<JellyfinSessionCredentials>> saveJellyfinCredentials(
    SaveJellyfinCredentialsRequest request,
  ) async {
    final JellyfinSessionCredentials candidate = request.credentials;
    final String? normalizedServerUrl =
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(candidate.serverUrl);
    if (normalizedServerUrl == null) {
      return ObjectResult<JellyfinSessionCredentials>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Jellyfin serverUrl must be a valid HTTP or HTTPS base URL '
              'without userInfo, query parameters, or fragments.',
        ),
      );
    }

    final String serverId = candidate.serverId.trim();
    final String userId = candidate.userId.trim();
    final String deviceId = candidate.deviceId.trim();
    final String username = candidate.username.trim();
    final String accessToken = candidate.accessToken.trim();

    if (serverId.isEmpty ||
        userId.isEmpty ||
        deviceId.isEmpty ||
        username.isEmpty ||
        accessToken.isEmpty) {
      return ObjectResult<JellyfinSessionCredentials>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Jellyfin session credentials require non-empty serverId, '
              'userId, deviceId, username, and accessToken fields.',
        ),
      );
    }

    final JellyfinSessionCredentials normalizedCredentials =
        JellyfinSessionCredentials(
          serverUrl: normalizedServerUrl,
          serverId: serverId,
          userId: userId,
          deviceId: deviceId,
          username: username,
          accessToken: accessToken,
        );

    final Map<String, Object> serializedPayload = <String, Object>{
      _serverUrlField: normalizedCredentials.serverUrl,
      _serverIdField: normalizedCredentials.serverId,
      _userIdField: normalizedCredentials.userId,
      _deviceIdField: normalizedCredentials.deviceId,
      _usernameField: normalizedCredentials.username,
      _accessTokenField: normalizedCredentials.accessToken,
    };

    try {
      await _secureKeyValueStore.writeSecret(
        jellyfinStorageKey,
        jsonEncode(serializedPayload),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<JellyfinSessionCredentials>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to write encrypted Jellyfin session credentials to '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<JellyfinSessionCredentials>.success(
      actionType: request.actionType,
      data: normalizedCredentials,
    );
  }

  @override
  Future<ActionResult> clearJellyfinCredentials(
    ClearJellyfinCredentialsRequest request,
  ) async {
    try {
      await _secureKeyValueStore.deleteSecret(jellyfinStorageKey);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to clear Jellyfin session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ActionResult.success(actionType: request.actionType);
  }

  @override
  Future<ObjectResult<SeerrSessionCredentials?>> getSeerrCredentials(
    GetSeerrCredentialsRequest request,
  ) async {
    final String? rawPayload;
    try {
      rawPayload = await _secureKeyValueStore.readSecret(seerrStorageKey);
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<SeerrSessionCredentials?>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageReadFailed,
          localizationKey: OpenfinErrorLocalizationKeys.secureStorageReadFailed,
          technicalMessage:
              'Failed to read Seerr session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    if (rawPayload == null) {
      return ObjectResult<SeerrSessionCredentials?>.success(
        actionType: request.actionType,
        data: null,
      );
    }

    return _decodeSeerrPayload(
      rawPayload: rawPayload,
      actionType: request.actionType,
    );
  }

  @override
  Future<ObjectResult<SeerrSessionCredentials>> saveSeerrCredentials(
    SaveSeerrCredentialsRequest request,
  ) async {
    final SeerrSessionCredentials candidate = request.credentials;
    final String? normalizedServerUrl =
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(candidate.serverUrl);
    if (normalizedServerUrl == null) {
      return ObjectResult<SeerrSessionCredentials>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Seerr serverUrl must be a valid HTTP or HTTPS base URL without '
              'userInfo, query parameters, or fragments.',
        ),
      );
    }

    final String userId = candidate.userId.trim();
    final String username = candidate.username.trim();
    final String sessionCredential = candidate.sessionCredential.trim();

    if (userId.isEmpty || username.isEmpty || sessionCredential.isEmpty) {
      return ObjectResult<SeerrSessionCredentials>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerCredentials,
          localizationKey:
              OpenfinErrorLocalizationKeys.invalidServerCredentials,
          technicalMessage:
              'Seerr session credentials require non-empty userId, username, '
              'and sessionCredential fields.',
        ),
      );
    }

    final SeerrSessionCredentials normalizedCredentials =
        SeerrSessionCredentials(
          serverUrl: normalizedServerUrl,
          authMode: candidate.authMode,
          userId: userId,
          username: username,
          sessionCredential: sessionCredential,
        );

    final Map<String, Object> serializedPayload = <String, Object>{
      _serverUrlField: normalizedCredentials.serverUrl,
      _authModeField: normalizedCredentials.authMode.storageValue,
      _userIdField: normalizedCredentials.userId,
      _usernameField: normalizedCredentials.username,
      _sessionCredentialField: normalizedCredentials.sessionCredential,
    };

    try {
      await _secureKeyValueStore.writeSecret(
        seerrStorageKey,
        jsonEncode(serializedPayload),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<SeerrSessionCredentials>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to write encrypted Seerr session credentials to '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ObjectResult<SeerrSessionCredentials>.success(
      actionType: request.actionType,
      data: normalizedCredentials,
    );
  }

  @override
  Future<ActionResult> clearSeerrCredentials(
    ClearSeerrCredentialsRequest request,
  ) async {
    try {
      await _secureKeyValueStore.deleteSecret(seerrStorageKey);
    } on Object catch (caughtError, stackTrace) {
      return ActionResult.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.secureStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.secureStorageWriteFailed,
          technicalMessage:
              'Failed to clear Seerr session credentials from '
              'SecureKeyValueStore.',
          cause: caughtError,
          stackTrace: stackTrace,
        ),
      );
    }

    return ActionResult.success(actionType: request.actionType);
  }

  /// Decodes and schema-validates a stored Jellyfin JSON [rawPayload].
  ///
  /// Any malformed JSON, wrong field type, blank field, invalid URL or
  /// forbidden `password` key yields `secureCredentialsCorrupted`. The raw
  /// payload is never echoed into diagnostics (only the exception type is
  /// kept as `cause`) because `FormatException` messages embed payload text.
  ObjectResult<JellyfinSessionCredentials?> _decodeJellyfinPayload({
    required String rawPayload,
    required ResultActionType actionType,
  }) {
    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?> ||
          decodedJson.containsKey(_forbiddenPasswordField)) {
        return _corruptedCredentialsResult<JellyfinSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Jellyfin credentials payload failed JSON schema checks.',
        );
      }

      final Object? serverUrlRaw = decodedJson[_serverUrlField];
      final Object? serverIdRaw = decodedJson[_serverIdField];
      final Object? userIdRaw = decodedJson[_userIdField];
      final Object? deviceIdRaw = decodedJson[_deviceIdField];
      final Object? usernameRaw = decodedJson[_usernameField];
      final Object? accessTokenRaw = decodedJson[_accessTokenField];

      if (serverUrlRaw is! String ||
          serverIdRaw is! String ||
          userIdRaw is! String ||
          deviceIdRaw is! String ||
          usernameRaw is! String ||
          accessTokenRaw is! String) {
        return _corruptedCredentialsResult<JellyfinSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Jellyfin credentials payload is missing required string '
              'fields.',
        );
      }

      final String? normalizedServerUrl =
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(serverUrlRaw);
      final String serverId = serverIdRaw.trim();
      final String userId = userIdRaw.trim();
      final String deviceId = deviceIdRaw.trim();
      final String username = usernameRaw.trim();
      final String accessToken = accessTokenRaw.trim();

      if (normalizedServerUrl == null ||
          serverId.isEmpty ||
          userId.isEmpty ||
          deviceId.isEmpty ||
          username.isEmpty ||
          accessToken.isEmpty) {
        return _corruptedCredentialsResult<JellyfinSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Jellyfin credentials contained an invalid URL or blank '
              'required field.',
        );
      }

      return ObjectResult<JellyfinSessionCredentials?>.success(
        actionType: actionType,
        data: JellyfinSessionCredentials(
          serverUrl: normalizedServerUrl,
          serverId: serverId,
          userId: userId,
          deviceId: deviceId,
          username: username,
          accessToken: accessToken,
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return _corruptedCredentialsResult<JellyfinSessionCredentials?>(
        actionType: actionType,
        technicalMessage:
            'Stored Jellyfin credentials JSON could not be decoded.',
        cause: caughtError.runtimeType,
        stackTrace: stackTrace,
      );
    }
  }

  /// Decodes and schema-validates a stored Seerr JSON [rawPayload].
  ///
  /// Mirrors [_decodeJellyfinPayload], additionally requiring a known
  /// `authMode` storage value.
  ObjectResult<SeerrSessionCredentials?> _decodeSeerrPayload({
    required String rawPayload,
    required ResultActionType actionType,
  }) {
    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?> ||
          decodedJson.containsKey(_forbiddenPasswordField)) {
        return _corruptedCredentialsResult<SeerrSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials payload failed JSON schema checks.',
        );
      }

      final Object? serverUrlRaw = decodedJson[_serverUrlField];
      final Object? authModeRaw = decodedJson[_authModeField];
      final Object? userIdRaw = decodedJson[_userIdField];
      final Object? usernameRaw = decodedJson[_usernameField];
      final Object? sessionCredentialRaw = decodedJson[_sessionCredentialField];

      if (serverUrlRaw is! String ||
          authModeRaw is! String ||
          userIdRaw is! String ||
          usernameRaw is! String ||
          sessionCredentialRaw is! String) {
        return _corruptedCredentialsResult<SeerrSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials payload is missing required string '
              'fields.',
        );
      }

      final String? normalizedServerUrl =
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(serverUrlRaw);
      final SeerrAuthMode? authMode = SeerrAuthMode.tryFromStorageValue(
        authModeRaw,
      );
      final String userId = userIdRaw.trim();
      final String username = usernameRaw.trim();
      final String sessionCredential = sessionCredentialRaw.trim();

      if (normalizedServerUrl == null ||
          authMode == null ||
          userId.isEmpty ||
          username.isEmpty ||
          sessionCredential.isEmpty) {
        return _corruptedCredentialsResult<SeerrSessionCredentials?>(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials contained an invalid URL, unknown '
              'authMode, or blank required field.',
        );
      }

      return ObjectResult<SeerrSessionCredentials?>.success(
        actionType: actionType,
        data: SeerrSessionCredentials(
          serverUrl: normalizedServerUrl,
          authMode: authMode,
          userId: userId,
          username: username,
          sessionCredential: sessionCredential,
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return _corruptedCredentialsResult<SeerrSessionCredentials?>(
        actionType: actionType,
        technicalMessage: 'Stored Seerr credentials JSON could not be decoded.',
        cause: caughtError.runtimeType,
        stackTrace: stackTrace,
      );
    }
  }

  /// Builds the structured `secureCredentialsCorrupted` failure shared by
  /// both decoders, carrying only redaction-safe diagnostics.
  static ObjectResult<T> _corruptedCredentialsResult<T>({
    required ResultActionType actionType,
    required String technicalMessage,
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return ObjectResult<T>.failure(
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
