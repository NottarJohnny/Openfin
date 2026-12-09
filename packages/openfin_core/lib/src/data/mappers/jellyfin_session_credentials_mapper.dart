import 'dart:convert';

import '../../domain/constants/openfin_error_codes.dart';
import '../../domain/constants/openfin_error_localization_keys.dart';
import '../../domain/models/credentials/jellyfin_session_credentials.dart';
import '../../domain/models/credentials/openfin_server_url_validator.dart';
import '../../domain/results/object_result.dart';
import '../../domain/results/openfin_error.dart';
import '../../domain/results/result_action_type.dart';
import '../../domain/results/result_status.dart';

/// Internal data-layer mapper that validates, normalizes, JSON-encodes, and
/// schema-decodes persisted [JellyfinSessionCredentials] vault payloads.
///
/// Enforces passwordless storage (`password` keys are rejected as corrupted)
/// and redacts raw JSON text from [OpenfinError.cause] when decoding fails so
/// secret tokens embedded in malformed payloads never leak into diagnostics.
final class JellyfinSessionCredentialsMapper {
  /// Creates a stateless [JellyfinSessionCredentialsMapper].
  const JellyfinSessionCredentialsMapper();

  /// JSON field holding the canonical Jellyfin server base URL.
  static const String _serverUrlField = 'serverUrl';

  /// JSON field holding the Jellyfin server identifier.
  static const String _serverIdField = 'serverId';

  /// JSON field holding the authenticated Jellyfin user identifier.
  static const String _userIdField = 'userId';

  /// JSON field holding the Jellyfin client device identifier.
  static const String _deviceIdField = 'deviceId';

  /// JSON field holding the Jellyfin display username.
  static const String _usernameField = 'username';

  /// JSON field holding the opaque Jellyfin access token.
  static const String _accessTokenField = 'accessToken';

  /// Forbidden JSON field: raw passwords must never exist in vault storage.
  static const String _forbiddenPasswordField = 'password';

  /// Validates and trims [candidate] before any encrypted keyring write occurs.
  ///
  /// Returns `ResultStatus.validationError` with
  /// [OpenfinErrorCodes.invalidServerUrl] when `serverUrl` is not a canonical
  /// HTTPS base URL, or [OpenfinErrorCodes.invalidServerCredentials] when
  /// any required string identifier or token is blank after trimming.
  ObjectResult<JellyfinSessionCredentials> validateAndNormalize(
    JellyfinSessionCredentials candidate,
    ResultActionType actionType,
  ) {
    final String? normalizedServerUrl =
        OpenfinServerUrlValidator.tryNormalizeBaseUrl(candidate.serverUrl);
    if (normalizedServerUrl == null) {
      return ObjectResult<JellyfinSessionCredentials>.failure(
        actionType: actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Jellyfin serverUrl must be a valid HTTPS base URL without '
              'userInfo, query parameters, or fragments.',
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
        actionType: actionType,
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

    return ObjectResult<JellyfinSessionCredentials>.success(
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
  }

  /// Serializes normalized [credentials] into a passwordless JSON payload.
  String encodeToJson(JellyfinSessionCredentials credentials) {
    return jsonEncode(<String, Object>{
      _serverUrlField: credentials.serverUrl,
      _serverIdField: credentials.serverId,
      _userIdField: credentials.userId,
      _deviceIdField: credentials.deviceId,
      _usernameField: credentials.username,
      _accessTokenField: credentials.accessToken,
    });
  }

  /// Decodes and schema-validates a stored Jellyfin JSON [rawPayload].
  ///
  /// Malformed JSON, wrong field types, blank strings, invalid base URLs, or a
  /// forbidden `password` field return
  /// [OpenfinErrorCodes.secureCredentialsCorrupted]. Only
  /// `caughtError.runtimeType` is recorded as `cause` because
  /// [FormatException] messages embed slices of the raw secret payload.
  ObjectResult<JellyfinSessionCredentials?> decodeFromJson(
    String rawPayload,
    ResultActionType actionType,
  ) {
    try {
      final Object? decodedJson = jsonDecode(rawPayload);
      if (decodedJson is! Map<Object?, Object?> ||
          decodedJson.containsKey(_forbiddenPasswordField)) {
        return _buildCorruptedResult(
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
        return _buildCorruptedResult(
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
        return _buildCorruptedResult(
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
      return _buildCorruptedResult(
        actionType: actionType,
        technicalMessage:
            'Stored Jellyfin credentials JSON could not be decoded.',
        cause: caughtError.runtimeType,
        stackTrace: stackTrace,
      );
    }
  }

  /// Builds a redaction-safe `secureCredentialsCorrupted` failure result.
  static ObjectResult<JellyfinSessionCredentials?> _buildCorruptedResult({
    required ResultActionType actionType,
    required String technicalMessage,
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return ObjectResult<JellyfinSessionCredentials?>.failure(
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
