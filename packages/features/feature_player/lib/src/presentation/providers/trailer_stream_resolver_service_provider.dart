import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [TrailerStreamResolverService] for fullscreen trailer playback.
///
/// Overridden in `apps/openfin_mobile` with
/// `YoutubeExplodeTrailerStreamResolverService`.
final Provider<TrailerStreamResolverService>
trailerStreamResolverServiceProvider = Provider<TrailerStreamResolverService>(
  (Ref ref) => const UnconfiguredTrailerStreamResolverService(),
);
