import 'package:dio/dio.dart';
import 'package:openfin_connector_jellyfin/src/data/client/jellyfin_dio_error_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('JellyfinDioErrorMapperTest', () {
    final RequestOptions sampleOptions = RequestOptions(
      path: 'https://jellyfin.example.com/Users/Me',
    );

    // Context: Dio throws a receiveTimeout exception while waiting for Jellyfin.
    // Expected result: Maps to ResultStatus.offline and jellyfinServerTimeout.
    test('mapDioException_timeout_returnsOfflineTimeoutError', () {
      final DioException exception = DioException(
        requestOptions: sampleOptions,
        type: DioExceptionType.receiveTimeout,
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.offline);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinServerTimeout);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinServerTimeout,
      );
    });

    // Context: Dio throws a badCertificate exception during TLS handshake with Jellyfin.
    // Expected result: Maps to ResultStatus.offline and jellyfinTlsCertificateError.
    test('mapDioException_badCertificate_returnsOfflineTlsError', () {
      final DioException exception = DioException(
        requestOptions: sampleOptions,
        type: DioExceptionType.badCertificate,
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.offline);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinTlsCertificateError);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinTlsCertificateError,
      );
    });

    // Context: Dio throws a connectionError because DNS resolution or TCP connect failed.
    // Expected result: Maps to ResultStatus.offline and jellyfinServerUnreachable.
    test('mapDioException_connectionError_returnsOfflineUnreachableError', () {
      final DioException exception = DioException(
        requestOptions: sampleOptions,
        type: DioExceptionType.connectionError,
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.offline);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinServerUnreachable);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
      );
    });

    // Context: POST Users/AuthenticateByName returns HTTP 401 Unauthorized.
    // Expected result: Maps to ResultStatus.unauthorized and jellyfinInvalidCredentials.
    test('mapDioException_auth401_returnsInvalidCredentials', () {
      final DioException exception = DioException.badResponse(
        statusCode: 401,
        requestOptions: sampleOptions,
        response: Response<Object?>(
          requestOptions: sampleOptions,
          statusCode: 401,
        ),
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: true,
          );

      expect(mapped.status, ResultStatus.unauthorized);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinInvalidCredentials);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinInvalidCredentials,
      );
    });

    // Context: An authenticated Jellyfin session call returns HTTP 401 Unauthorized.
    // Expected result: Maps to ResultStatus.unauthorized and jellyfinSessionExpired.
    test('mapDioException_session401_returnsSessionExpired', () {
      final DioException exception = DioException.badResponse(
        statusCode: 401,
        requestOptions: sampleOptions,
        response: Response<Object?>(
          requestOptions: sampleOptions,
          statusCode: 401,
        ),
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.unauthorized);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinSessionExpired);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
      );
    });

    // Context: An authenticated Jellyfin session call returns HTTP 403 Forbidden.
    // Expected result: Maps to ResultStatus.unauthorized and jellyfinInsufficientPermissions.
    test('mapDioException_session403_returnsInsufficientPermissions', () {
      final DioException exception = DioException.badResponse(
        statusCode: 403,
        requestOptions: sampleOptions,
        response: Response<Object?>(
          requestOptions: sampleOptions,
          statusCode: 403,
        ),
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.unauthorized);
      expect(
        mapped.error.code,
        OpenfinErrorCodes.jellyfinInsufficientPermissions,
      );
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinInsufficientPermissions,
      );
    });

    // Context: Jellyfin server responds with HTTP 500 Internal Server Error.
    // Expected result: Maps to ResultStatus.failure and jellyfinUnexpectedResponse.
    test('mapDioException_http500_returnsUnexpectedResponse', () {
      final DioException exception = DioException.badResponse(
        statusCode: 500,
        requestOptions: sampleOptions,
        response: Response<Object?>(
          requestOptions: sampleOptions,
          statusCode: 500,
        ),
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          JellyfinDioErrorMapper.mapDioException(
            exception,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.failure);
      expect(mapped.error.code, OpenfinErrorCodes.jellyfinUnexpectedResponse);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.jellyfinUnexpectedResponse,
      );
    });
  });
}
