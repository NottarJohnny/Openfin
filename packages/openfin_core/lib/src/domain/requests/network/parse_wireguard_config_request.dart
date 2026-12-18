import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to parse and validate a standard `wg-quick` `.conf` or
/// QR payload string entirely in memory.
///
/// ### Security Invariant
/// - [toString] masks [rawConfigText] as `<redacted>` so `PrivateKey` and
///   `PresharedKey` lines inside unparsed `.conf` text are never logged.
@immutable
final class ParseWireguardConfigRequest extends BaseRequest {
  /// Creates a [ParseWireguardConfigRequest] for [rawConfigText].
  const ParseWireguardConfigRequest({
    required this.rawConfigText,
    this.suggestedProfileName,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.command);

  /// Placeholder emitted in [toString] instead of [rawConfigText].
  static const String redactedConfigPlaceholder = '<redacted>';

  /// Raw `wg-quick` `.conf` or QR code text held in memory.
  final String rawConfigText;

  /// Optional profile name suggested by an imported filename.
  final String? suggestedProfileName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ParseWireguardConfigRequest &&
        other.rawConfigText == rawConfigText &&
        other.suggestedProfileName == suggestedProfileName &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode =>
      Object.hash(rawConfigText, suggestedProfileName, correlationId, serverId);

  @override
  String toString() {
    return 'ParseWireguardConfigRequest('
        'rawConfigText: $redactedConfigPlaceholder, '
        'suggestedProfileName: $suggestedProfileName, '
        'correlationId: $correlationId, '
        'serverId: $serverId'
        ')';
  }
}
