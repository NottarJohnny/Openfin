import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to restore Openfin's default theme mode, default
/// 3-role accent color palette, and/or default Reduced Transparency setting.
@immutable
final class ResetThemePreferencesRequest extends BaseRequest {
  /// Creates a [ResetThemePreferencesRequest].
  ///
  /// [resetThemeMode], [resetAccentPalette], and [resetReducedTransparency] all
  /// default to `true`.
  const ResetThemePreferencesRequest({
    this.resetThemeMode = true,
    this.resetAccentPalette = true,
    this.resetReducedTransparency = true,
    super.correlationId,
  }) : super(actionType: ResultActionType.update);

  /// Whether to restore the active theme mode back to
  /// `OpenfinThemeMode.system`.
  final bool resetThemeMode;

  /// Whether to restore Primary, Secondary, and Tertiary accent colors back to
  /// `OpenfinAccentPalette.defaultPalette`.
  final bool resetAccentPalette;

  /// Whether to restore Reduced Transparency back to `false`.
  final bool resetReducedTransparency;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetThemePreferencesRequest &&
        other.resetThemeMode == resetThemeMode &&
        other.resetAccentPalette == resetAccentPalette &&
        other.resetReducedTransparency == resetReducedTransparency &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    resetThemeMode,
    resetAccentPalette,
    resetReducedTransparency,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'ResetThemePreferencesRequest('
        'resetThemeMode: $resetThemeMode, '
        'resetAccentPalette: $resetAccentPalette, '
        'resetReducedTransparency: $resetReducedTransparency'
        ')';
  }
}
