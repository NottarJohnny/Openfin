import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to update one or more text subtitle appearance
/// preference fields.
@immutable
final class UpdateSubtitlePreferencesRequest extends BaseRequest {
  /// Creates an [UpdateSubtitlePreferencesRequest].
  const UpdateSubtitlePreferencesRequest({
    this.showBackground,
    this.backgroundOpacity,
    this.fontSize,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Optional updated background visibility toggle.
  final bool? showBackground;

  /// Optional updated background opacity (`0.0`–`1.0`).
  final double? backgroundOpacity;

  /// Optional updated logical font size (`14.0`–`40.0`).
  final double? fontSize;

  /// Returns `true` when at least one preference field is specified.
  bool get hasChanges =>
      showBackground != null || backgroundOpacity != null || fontSize != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateSubtitlePreferencesRequest &&
        other.showBackground == showBackground &&
        other.backgroundOpacity == backgroundOpacity &&
        other.fontSize == fontSize &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    showBackground,
    backgroundOpacity,
    fontSize,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'UpdateSubtitlePreferencesRequest('
        'showBackground: $showBackground, '
        'backgroundOpacity: $backgroundOpacity, '
        'fontSize: $fontSize'
        ')';
  }
}
