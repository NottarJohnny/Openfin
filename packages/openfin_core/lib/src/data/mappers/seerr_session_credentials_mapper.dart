import 'dart:convert';

import '../../domain/constants/openfin_error_codes.dart';
import '../../domain/constants/openfin_error_localization_keys.dart';
import '../../domain/models/credentials/openfin_server_url_validator.dart';
import '../../domain/models/credentials/seerr_session_credentials.dart';
import '../../domain/models/network/ip_cidr_block.dart';
import '../../domain/models/seerr/seerr_auth_mode.dart';
import '../../domain/results/object_result.dart';
import '../../domain/results/openfin_error.dart';
import '../../domain/results/result_action_type.dart';
import '../../domain/results/result_status.dart';

/// Internal data-layer mapper that validates, normalizes, JSON-encodes, and
/// schema-decodes persisted [SeerrSessionCredentials] vault payloads.
///
/// Enforces known [SeerrAuthMode] storage values, passwordless persistence
/// (`password` keys are rejected as corrupted), and secret-redacted error
/// diagnostics when JSON decoding fails.
final class SeerrSessionCredentialsMapper {
  /// Creates a stateless [SeerrSessionCredentialsMapper].
  const SeerrSessionCredentialsMapper();

  /// JSON field holding the canonical Seerr Web Mode server base URL.
  static const String _serverUrlField = 'serverUrl';

  /// Optional JSON field holding the dedicated VPN Mode server base URL.
  static const String _vpnServerUrlField = 'vpnServerUrl';

  /// Optional JSON boolean field controlling whether VPN mode shares
  /// `serverUrl` (defaults to `true` when absent in v1 records).
  static const String _useSameUrlForVpnField = 'useSameUrlForVpn';

  /// JSON field holding the [SeerrAuthMode.storageValue] identifier.
  static const String _authModeField = 'authMode';

  /// JSON field holding the authenticated Seerr user identifier.
  static const String _userIdField = 'userId';

  /// JSON field holding the Seerr display username.
  static const String _usernameField = 'username';

  /// JSON field holding the opaque Seerr session credential.
  static const String _sessionCredentialField = 'sessionCredential';

  /// Forbidden JSON field: raw passwords must never exist in vault storage.
  static const String _forbiddenPasswordField = 'password';

  /// Validates and trims [candidate] before any encrypted keyring write occurs.
  ///
  /// Pass [allowedIpBlocks] from any configured WireGuard profile so explicit
  /// non-wildcard `[Peer] AllowedIPs` subnets are permitted for cleartext VPN
  /// server URLs alongside RFC 1918, CGNAT, IPv6 ULA, and tunnel-DNS targets.
  ///
  /// Returns `ResultStatus.validationError` with
  /// [OpenfinErrorCodes.invalidServerUrl] when `serverUrl` is not a canonical
  /// HTTPS base URL, or [OpenfinErrorCodes.invalidServerCredentials] when
  /// `userId`, `username`, or `sessionCredential` is blank after trimming.
  ObjectResult<SeerrSessionCredentials> validateAndNormalize(
    SeerrSessionCredentials candidate,
    ResultActionType actionType, {
    Iterable<IpCidrBlock> allowedIpBlocks = const <IpCidrBlock>[],
  }) {
    final bool useSameUrlForVpn = candidate.useSameUrlForVpn;
    final String trimmedWebUrl = candidate.serverUrl.trim();
    final String trimmedVpnUrl = (candidate.vpnServerUrl ?? '').trim();

    String normalizedServerUrl = '';
    if (useSameUrlForVpn || trimmedWebUrl.isNotEmpty) {
      final String? validatedWebUrl =
          OpenfinServerUrlValidator.tryNormalizeBaseUrl(trimmedWebUrl);
      if (validatedWebUrl == null) {
        return ObjectResult<SeerrSessionCredentials>.failure(
          actionType: actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.invalidServerUrl,
            localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
            technicalMessage:
                'Seerr serverUrl must be a valid HTTPS base URL without '
                'userInfo, query parameters, or fragments.',
          ),
        );
      }
      normalizedServerUrl = validatedWebUrl;
    }

    String? normalizedVpnServerUrl;
    if (trimmedVpnUrl.isNotEmpty) {
      normalizedVpnServerUrl =
          OpenfinServerUrlValidator.tryNormalizeVpnServerUrl(
            trimmedVpnUrl,
            allowedIpBlocks: allowedIpBlocks,
          );
      if (normalizedVpnServerUrl == null) {
        return ObjectResult<SeerrSessionCredentials>.failure(
          actionType: actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.disallowedVpnServerUrl,
            localizationKey:
                OpenfinErrorLocalizationKeys.disallowedVpnServerUrl,
            technicalMessage:
                'Seerr vpnServerUrl must be an HTTPS base URL or a '
                'private-subnet / tunnel-DNS HTTP endpoint.',
          ),
        );
      }
    }

    if (!useSameUrlForVpn &&
        normalizedServerUrl.isEmpty &&
        normalizedVpnServerUrl == null) {
      return ObjectResult<SeerrSessionCredentials>.failure(
        actionType: actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.invalidServerUrl,
          localizationKey: OpenfinErrorLocalizationKeys.invalidServerUrl,
          technicalMessage:
              'Seerr credentials require at least one valid Web or VPN server '
              'URL.',
        ),
      );
    }

    final String userId = candidate.userId.trim();
    final String username = candidate.username.trim();
    final String sessionCredential = candidate.sessionCredential.trim();

    if (userId.isEmpty || username.isEmpty || sessionCredential.isEmpty) {
      return ObjectResult<SeerrSessionCredentials>.failure(
        actionType: actionType,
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

    return ObjectResult<SeerrSessionCredentials>.success(
      actionType: actionType,
      data: SeerrSessionCredentials(
        serverUrl: normalizedServerUrl,
        vpnServerUrl: normalizedVpnServerUrl,
        useSameUrlForVpn: useSameUrlForVpn,
        authMode: candidate.authMode,
        userId: userId,
        username: username,
        sessionCredential: sessionCredential,
      ),
    );
  }

  /// Serializes normalized [credentials] into a passwordless JSON payload.
  ///
  /// Omits `useSameUrlForVpn` when `true` (the v1 default) and `vpnServerUrl`
  /// when `null` so default single-URL records remain byte-compatible with the
  /// v1 JSON vault schema.
  String encodeToJson(SeerrSessionCredentials credentials) {
    return jsonEncode(<String, Object?>{
      _serverUrlField: credentials.serverUrl,
      if (!credentials.useSameUrlForVpn)
        _useSameUrlForVpnField: credentials.useSameUrlForVpn,
      if (credentials.vpnServerUrl != null)
        _vpnServerUrlField: credentials.vpnServerUrl,
      _authModeField: credentials.authMode.storageValue,
      _userIdField: credentials.userId,
      _usernameField: credentials.username,
      _sessionCredentialField: credentials.sessionCredential,
    });
  }

  /// Decodes and schema-validates a stored Seerr JSON [rawPayload].
  ///
  /// Malformed JSON, wrong field types, unknown [SeerrAuthMode] values, blank
  /// strings, invalid base URLs, or a forbidden `password` field return
  /// [OpenfinErrorCodes.secureCredentialsCorrupted]. Only
  /// `caughtError.runtimeType` is recorded as `cause` so raw secret payloads
  /// embedded in [FormatException] messages are never leaked.
  ObjectResult<SeerrSessionCredentials?> decodeFromJson(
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
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials payload is missing required string '
              'fields.',
        );
      }

      final Object? useSameUrlRaw = decodedJson[_useSameUrlForVpnField];
      if (useSameUrlRaw != null && useSameUrlRaw is! bool) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials contained a non-boolean '
              'useSameUrlForVpn field.',
        );
      }
      final bool useSameUrlForVpn = (useSameUrlRaw as bool?) ?? true;

      final Object? vpnServerUrlRaw = decodedJson[_vpnServerUrlField];
      if (vpnServerUrlRaw != null && vpnServerUrlRaw is! String) {
        return _buildCorruptedResult(
          actionType: actionType,
          technicalMessage:
              'Stored Seerr credentials contained a non-string vpnServerUrl '
              'field.',
        );
      }

      String? normalizedVpnServerUrl;
      if (vpnServerUrlRaw is String && vpnServerUrlRaw.trim().isNotEmpty) {
        normalizedVpnServerUrl =
            OpenfinServerUrlValidator.tryNormalizeStoredVpnServerUrl(
              vpnServerUrlRaw,
            );
        if (normalizedVpnServerUrl == null) {
          return _buildCorruptedResult(
            actionType: actionType,
            technicalMessage:
                'Stored Seerr credentials contained an invalid vpnServerUrl.',
          );
        }
      }

      String normalizedServerUrl = '';
      if (useSameUrlForVpn || serverUrlRaw.trim().isNotEmpty) {
        final String? validatedWebUrl =
            OpenfinServerUrlValidator.tryNormalizeBaseUrl(serverUrlRaw);
        if (validatedWebUrl == null) {
          return _buildCorruptedResult(
            actionType: actionType,
            technicalMessage:
                'Stored Seerr credentials contained an invalid HTTPS '
                'serverUrl.',
          );
        }
        normalizedServerUrl = validatedWebUrl;
      }

      final SeerrAuthMode? authMode = SeerrAuthMode.tryFromStorageValue(
        authModeRaw,
      );
      final String userId = userIdRaw.trim();
      final String username = usernameRaw.trim();
      final String sessionCredential = sessionCredentialRaw.trim();

      if ((!useSameUrlForVpn &&
              normalizedServerUrl.isEmpty &&
              normalizedVpnServerUrl == null) ||
          authMode == null ||
          userId.isEmpty ||
          username.isEmpty ||
          sessionCredential.isEmpty) {
        return _buildCorruptedResult(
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
          vpnServerUrl: normalizedVpnServerUrl,
          useSameUrlForVpn: useSameUrlForVpn,
          authMode: authMode,
          userId: userId,
          username: username,
          sessionCredential: sessionCredential,
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return _buildCorruptedResult(
        actionType: actionType,
        technicalMessage: 'Stored Seerr credentials JSON could not be decoded.',
        cause: caughtError.runtimeType,
        stackTrace: stackTrace,
      );
    }
  }

  /// Builds a redaction-safe `secureCredentialsCorrupted` failure result.
  static ObjectResult<SeerrSessionCredentials?> _buildCorruptedResult({
    required ResultActionType actionType,
    required String technicalMessage,
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return ObjectResult<SeerrSessionCredentials?>.failure(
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
