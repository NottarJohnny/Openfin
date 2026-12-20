import 'package:meta/meta.dart';

import '../models/credentials/openfin_server_url_validator.dart';

/// Structured, immutable error payload attached to failed or partially failed
/// [BaseResult] instances.
///
/// Separates machine-readable [code] and user-safe [localizationKey] from
/// diagnostic [technicalMessage], optional underlying [cause], and optional
/// [stackTrace] so UI layers never expose raw exception text to end users.
@immutable
final class OpenfinError {
  /// Creates a structured [OpenfinError].
  const OpenfinError({
    required this.code,
    required this.localizationKey,
    required this.technicalMessage,
    this.cause,
    this.stackTrace,
  });

  /// Stable, machine-readable error code (see `OpenfinErrorCodes`).
  final String code;

  /// Localization lookup key used by UI layers to resolve a user-safe message
  /// (see `OpenfinErrorLocalizationKeys`).
  final String localizationKey;

  /// Developer-oriented diagnostic description suitable for logs and tests.
  final String technicalMessage;

  /// Optional underlying exception or error object that triggered this failure.
  final Object? cause;

  /// Optional stack trace captured when the underlying failure occurred.
  final StackTrace? stackTrace;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OpenfinError &&
        other.code == code &&
        other.localizationKey == localizationKey &&
        other.technicalMessage == technicalMessage &&
        other.cause == cause &&
        other.stackTrace == stackTrace;
  }

  @override
  int get hashCode =>
      Object.hash(code, localizationKey, technicalMessage, cause, stackTrace);

  @override
  String toString() {
    final String redactedTechnicalMessage =
        OpenfinServerUrlValidator.redactCapabilityTokens(technicalMessage);
    return 'OpenfinError('
        'code: $code, '
        'localizationKey: $localizationKey, '
        'technicalMessage: $redactedTechnicalMessage'
        ')';
  }
}
