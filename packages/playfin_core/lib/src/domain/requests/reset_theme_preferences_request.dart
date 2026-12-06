import 'package:meta/meta.dart';

import '../results/result_action_type.dart';
import 'base_request.dart';

/// Request contract used to restore Playfin's default theme mode and/or
/// default 3-role accent color palette.
@immutable
final class ResetThemePreferencesRequest extends BaseRequest {
  /// Creates a [ResetThemePreferencesRequest].
  ///
  /// Both [resetThemeMode] and [resetAccentPalette] default to `true`.
  const ResetThemePreferencesRequest({
    this.resetThemeMode = true,
    this.resetAccentPalette = true,
    super.correlationId,
  }) : super(actionType: ResultActionType.update);

  /// Whether to restore the active theme mode back to [PlayfinThemeMode.system].
  final bool resetThemeMode;

  /// Whether to restore Primary, Secondary, and Tertiary accent colors back to
  /// `PlayfinAccentPalette.defaultPalette`.
  final bool resetAccentPalette;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ResetThemePreferencesRequest &&
        other.resetThemeMode == resetThemeMode &&
        other.resetAccentPalette == resetAccentPalette &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(resetThemeMode, resetAccentPalette, correlationId, serverId);

  @override
  String toString() {
    return 'ResetThemePreferencesRequest('
        'resetThemeMode: $resetThemeMode, '
        'resetAccentPalette: $resetAccentPalette'
        ')';
  }
}
