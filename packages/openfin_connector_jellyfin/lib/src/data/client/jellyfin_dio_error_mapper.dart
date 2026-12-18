import 'dart:io';

import 'package:dio/dio.dart';
import 'package:openfin_core/openfin_core.dart';

/// Translates `DioException` instances into structured Openfin [ResultStatus]
/// and [OpenfinError] pairs without leaking raw HTTP payloads or secrets.
abstract final class JellyfinDioErrorMapper {
  static const int _httpUnauthorized = 401;
  static const int _httpForbidden = 403;
  static const int _httpBadGateway = 502;
  static const String _bridgeErrorHeaderName = 'x-openfin-bridge-error';
  static const String _bridgeTlsErrorCode = 'OPENFIN_WIREGUARD_TLS_ERROR';
  static const String _bridgeTimeoutErrorCode = 'OPENFIN_WIREGUARD_TIMEOUT';

  /// Maps a caught [dioException] into a typed
  /// `({ResultStatus status, OpenfinError error})`.
  ///
  /// ### Auth vs Session Status Semantics
  /// - When [isAuthenticationAttempt] is `true` (`POST Users/AuthenticateByName`),
  ///   HTTP `401` maps to [OpenfinErrorCodes.jellyfinInvalidCredentials] so the
  ///   sign-in form reports invalid username/password.
  /// - When [isAuthenticationAttempt] is `false` (authenticated session calls
  ///   such as `GET Users/Me`), HTTP `401` maps to
  ///   [OpenfinErrorCodes.jellyfinSessionExpired] to trigger the reconnect flow.
  /// - HTTP `403` maps to [OpenfinErrorCodes.jellyfinInsufficientPermissions]
  ///   so disabled/restricted accounts are clearly distinguished from expired
  ///   tokens without erasing valid session credentials.
  static ({ResultStatus status, OpenfinError error}) mapDioException(
    DioException dioException, {
    required bool isAuthenticationAttempt,
    StackTrace? stackTrace,
  }) {
    final StackTrace effectiveStackTrace =
        stackTrace ?? dioException.stackTrace;

    // WHY: Timeouts, TLS handshake failures, and socket/DNS connectivity errors
    // all represent transport reachability problems rather than invalid
    // credentials. Classifying them as `ResultStatus.offline` lets the UI and
    // state notifier preserve stored vault credentials and offer a one-tap
    // Retry action while still exposing specific localized diagnostics (TLS vs
    // timeout vs unreachable).
    switch (dioException.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return (
          status: ResultStatus.offline,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinServerTimeout,
            localizationKey: OpenfinErrorLocalizationKeys.jellyfinServerTimeout,
            technicalMessage:
                'Jellyfin request timed out (${dioException.type.name}).',
            cause: dioException,
            stackTrace: effectiveStackTrace,
          ),
        );

      case DioExceptionType.badCertificate:
        return (
          status: ResultStatus.offline,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinTlsCertificateError,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError,
            technicalMessage:
                'TLS certificate verification failed while connecting to '
                'Jellyfin.',
            cause: dioException,
            stackTrace: effectiveStackTrace,
          ),
        );

      case DioExceptionType.connectionError:
        if (_isTlsHandshakeCause(dioException.error)) {
          return (
            status: ResultStatus.offline,
            error: OpenfinError(
              code: OpenfinErrorCodes.jellyfinTlsCertificateError,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError,
              technicalMessage:
                  'TLS handshake failed while connecting to Jellyfin.',
              cause: dioException,
              stackTrace: effectiveStackTrace,
            ),
          );
        }
        return (
          status: ResultStatus.offline,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinServerUnreachable,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
            technicalMessage: 'Unable to reach the configured Jellyfin server.',
            cause: dioException,
            stackTrace: effectiveStackTrace,
          ),
        );

      case DioExceptionType.cancel:
        return (
          status: ResultStatus.cancelled,
          error: OpenfinError(
            code: OpenfinErrorCodes.unexpected,
            localizationKey: OpenfinErrorLocalizationKeys.unexpected,
            technicalMessage: 'Jellyfin HTTP request was cancelled.',
            cause: dioException,
            stackTrace: effectiveStackTrace,
          ),
        );

      case DioExceptionType.badResponse:
        final int? statusCode = dioException.response?.statusCode;
        final String? bridgeErrorCode = dioException.response?.headers.value(
          _bridgeErrorHeaderName,
        );
        return _mapHttpStatusCode(
          statusCode: statusCode,
          bridgeErrorCode: bridgeErrorCode,
          isAuthenticationAttempt: isAuthenticationAttempt,
          cause: dioException,
          stackTrace: effectiveStackTrace,
        );

      case DioExceptionType.unknown:
        if (_isTlsHandshakeCause(dioException.error)) {
          return (
            status: ResultStatus.offline,
            error: OpenfinError(
              code: OpenfinErrorCodes.jellyfinTlsCertificateError,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError,
              technicalMessage:
                  'TLS handshake failed while connecting to Jellyfin.',
              cause: dioException,
              stackTrace: effectiveStackTrace,
            ),
          );
        }
        if (dioException.error is SocketException ||
            dioException.error is HttpException) {
          return (
            status: ResultStatus.offline,
            error: OpenfinError(
              code: OpenfinErrorCodes.jellyfinServerUnreachable,
              localizationKey:
                  OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
              technicalMessage:
                  'Network socket error while communicating with Jellyfin.',
              cause: dioException,
              stackTrace: effectiveStackTrace,
            ),
          );
        }
        return (
          status: ResultStatus.failure,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
            technicalMessage:
                'Unexpected transport error while communicating with Jellyfin.',
            cause: dioException,
            stackTrace: effectiveStackTrace,
          ),
        );
    }
  }

  /// Maps non-2xx HTTP status codes returned by Jellyfin.
  static ({ResultStatus status, OpenfinError error}) _mapHttpStatusCode({
    required int? statusCode,
    required String? bridgeErrorCode,
    required bool isAuthenticationAttempt,
    required Object cause,
    StackTrace? stackTrace,
  }) {
    if (statusCode == _httpBadGateway &&
        bridgeErrorCode != null &&
        bridgeErrorCode.isNotEmpty) {
      return _mapLoopbackBridgeError(
        bridgeErrorCode: bridgeErrorCode,
        cause: cause,
        stackTrace: stackTrace,
      );
    }
    if (statusCode == _httpUnauthorized) {
      if (isAuthenticationAttempt) {
        return (
          status: ResultStatus.unauthorized,
          error: OpenfinError(
            code: OpenfinErrorCodes.jellyfinInvalidCredentials,
            localizationKey:
                OpenfinErrorLocalizationKeys.jellyfinInvalidCredentials,
            technicalMessage:
                'Jellyfin rejected sign-in credentials with HTTP 401.',
            cause: cause,
            stackTrace: stackTrace,
          ),
        );
      }

      return (
        status: ResultStatus.unauthorized,
        error: OpenfinError(
          code: OpenfinErrorCodes.jellyfinSessionExpired,
          localizationKey: OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
          technicalMessage:
              'Jellyfin rejected the persisted access token with HTTP 401.',
          cause: cause,
          stackTrace: stackTrace,
        ),
      );
    }

    if (statusCode == _httpForbidden) {
      return (
        status: ResultStatus.unauthorized,
        error: OpenfinError(
          code: OpenfinErrorCodes.jellyfinInsufficientPermissions,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions,
          technicalMessage:
              'Jellyfin user lacks required permissions or account is '
              'disabled (HTTP 403).',
          cause: cause,
          stackTrace: stackTrace,
        ),
      );
    }

    return (
      status: ResultStatus.failure,
      error: OpenfinError(
        code: OpenfinErrorCodes.jellyfinUnexpectedResponse,
        localizationKey:
            OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
        technicalMessage:
            'Jellyfin returned unexpected HTTP status code '
            '${statusCode ?? 'unknown'}.',
        cause: cause,
        stackTrace: stackTrace,
      ),
    );
  }

  static ({ResultStatus status, OpenfinError error}) _mapLoopbackBridgeError({
    required String bridgeErrorCode,
    required Object cause,
    StackTrace? stackTrace,
  }) {
    if (bridgeErrorCode ==
        OpenfinErrorCodes.wireguardTunnelDnsResolutionFailed) {
      return (
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardTunnelDnsResolutionFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardTunnelDnsResolutionFailed,
          technicalMessage:
              'Tunnel DNS failed to resolve the Jellyfin hostname inside VPN.',
          cause: cause,
          stackTrace: stackTrace,
        ),
      );
    }
    if (bridgeErrorCode == _bridgeTlsErrorCode) {
      return (
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.jellyfinTlsCertificateError,
          localizationKey:
              OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError,
          technicalMessage:
              'TLS verification failed inside the VPN tunnel while connecting '
              'to Jellyfin.',
          cause: cause,
          stackTrace: stackTrace,
        ),
      );
    }
    if (bridgeErrorCode == _bridgeTimeoutErrorCode) {
      return (
        status: ResultStatus.offline,
        error: OpenfinError(
          code: OpenfinErrorCodes.jellyfinServerTimeout,
          localizationKey: OpenfinErrorLocalizationKeys.jellyfinServerTimeout,
          technicalMessage:
              'Timed out connecting to Jellyfin inside the VPN tunnel.',
          cause: cause,
          stackTrace: stackTrace,
        ),
      );
    }
    return (
      status: ResultStatus.offline,
      error: OpenfinError(
        code: OpenfinErrorCodes.jellyfinServerUnreachable,
        localizationKey: OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
        technicalMessage:
            'Unable to reach Jellyfin inside the VPN tunnel ($bridgeErrorCode).',
        cause: cause,
        stackTrace: stackTrace,
      ),
    );
  }

  /// Returns `true` when [underlyingError] is a Dart TLS handshake or
  /// certificate verification exception.
  static bool _isTlsHandshakeCause(Object? underlyingError) {
    return underlyingError is HandshakeException ||
        underlyingError is TlsException;
  }
}
