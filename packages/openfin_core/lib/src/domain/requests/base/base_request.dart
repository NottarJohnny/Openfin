import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';

/// Abstract base contract for all typed service, repository, and use-case
/// request objects across Openfin.
///
/// Every domain operation accepts a dedicated subclass of [BaseRequest] rather
/// than an unstructured list of raw positional parameters, ensuring uniform
/// correlation tracing, server targeting, and action classification.
@immutable
abstract base class BaseRequest {
  /// Creates a [BaseRequest] with its semantic [actionType] and optional
  /// tracing/routing metadata ([correlationId], [serverId]).
  const BaseRequest({
    required this.actionType,
    this.correlationId,
    this.serverId,
  });

  /// Semantic verb describing the intent of this request.
  final ResultActionType actionType;

  /// Optional identifier used to correlate logs and diagnostics across layers.
  final String? correlationId;

  /// Optional identifier targeting a specific configured Jellyfin or Seerr
  /// server instance.
  final String? serverId;
}
