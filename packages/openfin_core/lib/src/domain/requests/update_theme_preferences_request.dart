import 'package:meta/meta.dart';

import '../models/openfin_theme_mode.dart';
import '../results/result_action_type.dart';
import 'base_request.dart';

/// Request contract used to update the active [OpenfinThemeMode] and/or any
/// subset of the 3-role opaque ARGB accent palette (**Primary**, **Secondary**,
/// **Tertiary**).
///
/// At least one field among [themeMode], [primaryColorValue],
/// [secondaryColorValue], and [tertiaryColorValue] must be non-null; otherwise
/// `ThemePreferencesService` rejects the request with
/// `ResultStatus.validationError`.
@immutable
final class UpdateThemePreferencesRequest extends BaseRequest {
  /// Creates an [UpdateThemePreferencesRequest] with one or more fields to
  /// update.
  const UpdateThemePreferencesRequest({
    this.themeMode,
    this.primaryColorValue,
    this.secondaryColorValue,
    this.tertiaryColorValue,
    super.correlationId,
  }) : super(actionType: ResultActionType.update);

  /// Optional new theme mode (**System**, **Light**, or **Dark**).
  final OpenfinThemeMode? themeMode;

  /// Optional new 32-bit opaque ARGB value for the primary accent role.
  final int? primaryColorValue;

  /// Optional new 32-bit opaque ARGB value for the secondary accent role.
  final int? secondaryColorValue;

  /// Optional new 32-bit opaque ARGB value for the tertiary accent role.
  final int? tertiaryColorValue;

  /// Returns `true` when at least one preference field is supplied for update.
  bool get hasAnyChange =>
      themeMode != null ||
      primaryColorValue != null ||
      secondaryColorValue != null ||
      tertiaryColorValue != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateThemePreferencesRequest &&
        other.themeMode == themeMode &&
        other.primaryColorValue == primaryColorValue &&
        other.secondaryColorValue == secondaryColorValue &&
        other.tertiaryColorValue == tertiaryColorValue &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    themeMode,
    primaryColorValue,
    secondaryColorValue,
    tertiaryColorValue,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'UpdateThemePreferencesRequest('
        'themeMode: $themeMode, '
        'primaryColorValue: $primaryColorValue, '
        'secondaryColorValue: $secondaryColorValue, '
        'tertiaryColorValue: $tertiaryColorValue'
        ')';
  }
}
