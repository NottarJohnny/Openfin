import 'package:meta/meta.dart';

import '../../models/preferences/openfin_theme_mode.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to update the active [OpenfinThemeMode], any subset of
/// the 3-role opaque ARGB accent palette (**Primary**, **Secondary**,
/// **Tertiary**), and/or [reducedTransparency].
///
/// At least one field among [themeMode], [primaryColorValue],
/// [secondaryColorValue], [tertiaryColorValue], and [reducedTransparency] must
/// be non-null; otherwise `ThemePreferencesService` rejects the request with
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
    this.reducedTransparency,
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

  /// Optional new Reduced Transparency accessibility preference value.
  final bool? reducedTransparency;

  /// Returns `true` when at least one preference field is supplied for update.
  bool get hasAnyChange =>
      themeMode != null ||
      primaryColorValue != null ||
      secondaryColorValue != null ||
      tertiaryColorValue != null ||
      reducedTransparency != null;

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
        other.reducedTransparency == reducedTransparency &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    themeMode,
    primaryColorValue,
    secondaryColorValue,
    tertiaryColorValue,
    reducedTransparency,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'UpdateThemePreferencesRequest('
        'themeMode: $themeMode, '
        'primaryColorValue: $primaryColorValue, '
        'secondaryColorValue: $secondaryColorValue, '
        'tertiaryColorValue: $tertiaryColorValue, '
        'reducedTransparency: $reducedTransparency'
        ')';
  }
}
