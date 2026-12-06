import 'package:meta/meta.dart';

/// Structured, immutable error payload attached to failed or partially failed
/// [BaseResult] instances.
///
/// Separates machine-readable [code] and user-safe [localizationKey] from
/// diagnostic [technicalMessage], optional underlying [cause], and optional
/// [stackTrace] so UI layers never expose raw exception text to end users.
@immutable
final class PlayfinError {
  /// Creates a structured [PlayfinError].
  const PlayfinError({
    required this.code,
    required this.localizationKey,
    required this.technicalMessage,
    this.cause,
    this.stackTrace,
  });

  /// Stable, machine-readable error code (see `PlayfinErrorCodes`).
  final String code;

  /// Localization lookup key used by UI layers to resolve a user-safe message
  /// (see `PlayfinErrorLocalizationKeys`).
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
    return other is PlayfinError &&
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
    return 'PlayfinError('
        'code: $code, '
        'localizationKey: $localizationKey, '
        'technicalMessage: $technicalMessage'
        ')';
  }
}
