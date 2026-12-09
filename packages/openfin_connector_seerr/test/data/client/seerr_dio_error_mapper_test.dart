import 'package:dio/dio.dart';
import 'package:openfin_connector_seerr/src/data/client/seerr_dio_error_mapper.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('SeerrDioErrorMapperTest', () {
    final RequestOptions sampleRequestOptions = RequestOptions(
      path: 'https://seerr.example.com/api/v1/auth/me',
    );

    // Context: Dio throws a connection, send, or receive timeout exception.
    // Expected result: Maps to ResultStatus.offline with seerrServerTimeout error code and localization key.
    test('mapDioException_timeout_returnsOfflineTimeoutResult', () {
      const List<DioExceptionType> timeoutTypes = <DioExceptionType>[
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ];

      for (final DioExceptionType timeoutType in timeoutTypes) {
        final DioException dioException = DioException(
          requestOptions: sampleRequestOptions,
          type: timeoutType,
        );

        final ({ResultStatus status, OpenfinError error}) mapped =
            SeerrDioErrorMapper.mapDioException(
              dioException,
              isAuthenticationAttempt: false,
            );

        expect(mapped.status, ResultStatus.offline, reason: timeoutType.name);
        expect(
          mapped.error.code,
          OpenfinErrorCodes.seerrServerTimeout,
          reason: timeoutType.name,
        );
        expect(
          mapped.error.localizationKey,
          OpenfinErrorLocalizationKeys.seerrServerTimeout,
          reason: timeoutType.name,
        );
      }
    });

    // Context: Dio rejects an untrusted or invalid TLS certificate via DioExceptionType.badCertificate.
    // Expected result: Maps to ResultStatus.offline with seerrTlsCertificateError code and localization key.
    test('mapDioException_badCertificate_returnsOfflineTlsResult', () {
      final DioException dioException = DioException(
        requestOptions: sampleRequestOptions,
        type: DioExceptionType.badCertificate,
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.offline);
      expect(mapped.error.code, OpenfinErrorCodes.seerrTlsCertificateError);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.seerrTlsCertificateError,
      );
    });

    // Context: Dio fails with a generic connectionError (DNS lookup failure or unreachable host).
    // Expected result: Maps to ResultStatus.offline with seerrServerUnreachable code and localization key.
    test('mapDioException_connectionError_returnsOfflineUnreachableResult', () {
      final DioException dioException = DioException(
        requestOptions: sampleRequestOptions,
        type: DioExceptionType.connectionError,
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.offline);
      expect(mapped.error.code, OpenfinErrorCodes.seerrServerUnreachable);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.seerrServerUnreachable,
      );
    });

    // Context: Seerr responds with HTTP 401 during an authenticated session validation call.
    // Expected result: Maps to ResultStatus.unauthorized with seerrSessionExpired.
    test('mapDioException_401OnSessionValidation_returnsSessionExpired', () {
      final DioException dioException = DioException.badResponse(
        statusCode: 401,
        requestOptions: sampleRequestOptions,
        response: Response<Object?>(
          requestOptions: sampleRequestOptions,
          statusCode: 401,
        ),
      );

      final ({ResultStatus status, OpenfinError error}) mapped =
          SeerrDioErrorMapper.mapDioException(
            dioException,
            isAuthenticationAttempt: false,
          );

      expect(mapped.status, ResultStatus.unauthorized);
      expect(mapped.error.code, OpenfinErrorCodes.seerrSessionExpired);
      expect(
        mapped.error.localizationKey,
        OpenfinErrorLocalizationKeys.seerrSessionExpired,
      );
    });

    // Context: Seerr responds with HTTP 403 during an authenticated session validation call.
    // Expected result: Maps to ResultStatus.unauthorized with seerrInsufficientPermissions instead of session expiry.
    test(
      'mapDioException_403OnSessionValidation_returnsInsufficientPermissions',
      () {
        final DioException dioException = DioException.badResponse(
          statusCode: 403,
          requestOptions: sampleRequestOptions,
          response: Response<Object?>(
            requestOptions: sampleRequestOptions,
            statusCode: 403,
          ),
        );

        final ({ResultStatus status, OpenfinError error}) mapped =
            SeerrDioErrorMapper.mapDioException(
              dioException,
              isAuthenticationAttempt: false,
            );

        expect(mapped.status, ResultStatus.unauthorized);
        expect(
          mapped.error.code,
          OpenfinErrorCodes.seerrInsufficientPermissions,
        );
        expect(
          mapped.error.localizationKey,
          OpenfinErrorLocalizationKeys.seerrInsufficientPermissions,
        );
      },
    );

    // Context: Seerr responds with HTTP 401 or HTTP 403 during a user sign-in attempt.
    // Expected result: Both status codes map to ResultStatus.unauthorized with seerrInvalidCredentials.
    test('mapDioException_401Or403OnLogin_returnsInvalidCredentials', () {
      for (final int statusCode in const <int>[401, 403]) {
        final DioException dioException = DioException.badResponse(
          statusCode: statusCode,
          requestOptions: sampleRequestOptions,
          response: Response<Object?>(
            requestOptions: sampleRequestOptions,
            statusCode: statusCode,
          ),
        );

        final ({ResultStatus status, OpenfinError error}) mapped =
            SeerrDioErrorMapper.mapDioException(
              dioException,
              isAuthenticationAttempt: true,
            );

        expect(mapped.status, ResultStatus.unauthorized, reason: '$statusCode');
        expect(
          mapped.error.code,
          OpenfinErrorCodes.seerrInvalidCredentials,
          reason: '$statusCode',
        );
        expect(
          mapped.error.localizationKey,
          OpenfinErrorLocalizationKeys.seerrInvalidCredentials,
          reason: '$statusCode',
        );
      }
    });
  });
}
