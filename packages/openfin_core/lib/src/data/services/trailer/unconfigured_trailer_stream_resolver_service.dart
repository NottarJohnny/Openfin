import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/trailer/resolved_trailer_stream.dart';
import '../../../domain/requests/trailer/resolve_trailer_stream_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/trailer/trailer_stream_resolver_service.dart';

/// Safe fallback implementation of [TrailerStreamResolverService] used when no
/// concrete stream resolver has been wired into the composition root.
final class UnconfiguredTrailerStreamResolverService
    implements TrailerStreamResolverService {
  /// Creates an [UnconfiguredTrailerStreamResolverService].
  const UnconfiguredTrailerStreamResolverService();

  static const OpenfinError _notConfiguredError = OpenfinError(
    code: OpenfinErrorCodes.trailerResolverNotConfigured,
    localizationKey: OpenfinErrorLocalizationKeys.trailerResolverNotConfigured,
    technicalMessage:
        'No TrailerStreamResolverService implementation is configured in the '
        'active composition root.',
  );

  @override
  Future<ObjectResult<ResolvedTrailerStream>> resolveTrailerStream(
    ResolveTrailerStreamRequest request,
  ) async {
    return ObjectResult<ResolvedTrailerStream>.failure(
      actionType: request.actionType,
      error: _notConfiguredError,
    );
  }
}
