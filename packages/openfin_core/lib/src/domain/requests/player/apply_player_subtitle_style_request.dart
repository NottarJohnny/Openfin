import 'package:meta/meta.dart';

import '../../models/player/player_subtitle_render_style.dart';
import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to apply updated text subtitle rendering styling on
/// an `OpenfinPlayerEngine`.
@immutable
final class ApplyPlayerSubtitleStyleRequest extends BaseRequest {
  /// Creates an [ApplyPlayerSubtitleStyleRequest].
  const ApplyPlayerSubtitleStyleRequest({
    required this.style,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Target subtitle rendering style.
  final PlayerSubtitleRenderStyle style;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ApplyPlayerSubtitleStyleRequest &&
        other.style == style &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(style, correlationId, serverId);

  @override
  String toString() {
    return 'ApplyPlayerSubtitleStyleRequest(style: $style)';
  }
}
