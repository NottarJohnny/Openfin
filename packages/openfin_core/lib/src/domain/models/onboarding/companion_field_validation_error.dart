import 'package:meta/meta.dart';

/// Structured field-level validation error returned in HTTP `400 Bad Request`
/// responses by the Phone Companion LAN onboarding server so the mobile browser
/// can render inline localized guidance without exposing raw secrets.
@immutable
final class CompanionFieldValidationError {
  /// Creates a [CompanionFieldValidationError].
  const CompanionFieldValidationError({
    required this.fieldKey,
    required this.errorCode,
    required this.localizationKey,
  });

  /// Stable field identifier matching the companion form input (for example,
  /// `wireguard.configText`, `jellyfin.webServerUrl`, `seerr.password`, or
  /// `payload`).
  final String fieldKey;

  /// Machine-readable error code from `OpenfinErrorCodes`.
  final String errorCode;

  /// Localization key resolved against the embedded companion dictionary.
  final String localizationKey;

  /// Serializes this field error into a JSON-compatible map.
  Map<String, Object?> toJson() {
    return <String, Object?>{
      'fieldKey': fieldKey,
      'errorCode': errorCode,
      'localizationKey': localizationKey,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CompanionFieldValidationError &&
        other.fieldKey == fieldKey &&
        other.errorCode == errorCode &&
        other.localizationKey == localizationKey;
  }

  @override
  int get hashCode => Object.hash(fieldKey, errorCode, localizationKey);

  @override
  String toString() {
    return 'CompanionFieldValidationError('
        'fieldKey: $fieldKey, '
        'errorCode: $errorCode, '
        'localizationKey: $localizationKey'
        ')';
  }
}
