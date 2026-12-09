import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Request contract used to resolve a localized [BootstrapGreeting] from
/// `BootstrapGreetingService`.
@immutable
final class GetBootstrapGreetingRequest extends BaseRequest {
  /// Creates a [GetBootstrapGreetingRequest] targeting [localeCode].
  const GetBootstrapGreetingRequest({
    required this.localeCode,
    super.correlationId,
  }) : super(actionType: ResultActionType.fetch);

  /// BCP-47 or language-only locale tag provided by the host application
  /// (for example, `'en'`, `'fr'`, or `'fr_CA'`).
  final String localeCode;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is GetBootstrapGreetingRequest &&
        other.localeCode == localeCode &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(localeCode, correlationId, serverId);

  @override
  String toString() {
    return 'GetBootstrapGreetingRequest('
        'localeCode: $localeCode, '
        'correlationId: $correlationId'
        ')';
  }
}
