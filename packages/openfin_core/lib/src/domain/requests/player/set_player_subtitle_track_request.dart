import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to select or disable the active subtitle track on an
/// `OpenfinPlayerEngine`.
@immutable
final class SetPlayerSubtitleTrackRequest extends BaseRequest {
  /// Creates a [SetPlayerSubtitleTrackRequest].
  ///
  /// Passing `trackId: null` and `externalSubtitleUrl: null` turns subtitles
  /// off.
  const SetPlayerSubtitleTrackRequest({
    this.trackId,
    this.externalSubtitleUrl,
    this.externalSubtitleTitle,
    this.externalSubtitleLanguageCode,
    this.isTextSubtitle = true,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Engine-native embedded subtitle track identifier, or `null` when
  /// disabling subtitles or loading [externalSubtitleUrl].
  final String? trackId;

  /// Optional HTTPS URL for loading an external subtitle file directly.
  final String? externalSubtitleUrl;

  /// Optional human-readable label for an external subtitle track.
  final String? externalSubtitleTitle;

  /// Optional ISO 639 language code for an external subtitle track.
  final String? externalSubtitleLanguageCode;

  /// Whether the selected subtitle track is plain text (`SRT`/`VTT`) eligible
  /// for user appearance styling overrides.
  final bool isTextSubtitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SetPlayerSubtitleTrackRequest &&
        other.trackId == trackId &&
        other.externalSubtitleUrl == externalSubtitleUrl &&
        other.externalSubtitleTitle == externalSubtitleTitle &&
        other.externalSubtitleLanguageCode == externalSubtitleLanguageCode &&
        other.isTextSubtitle == isTextSubtitle &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    trackId,
    externalSubtitleUrl,
    externalSubtitleTitle,
    externalSubtitleLanguageCode,
    isTextSubtitle,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'SetPlayerSubtitleTrackRequest('
        'trackId: $trackId, '
        'hasExternalSubtitleUrl: ${externalSubtitleUrl != null}, '
        'isTextSubtitle: $isTextSubtitle'
        ')';
  }
}
