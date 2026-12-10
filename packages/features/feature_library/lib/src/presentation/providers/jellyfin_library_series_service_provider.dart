import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active [JellyfinSeriesService] contract to
/// `feature_library`.
///
/// Defaults to [UnconfiguredJellyfinSeriesService] and is overridden in the
/// app composition root (`OpenfinMobileBootstrap`) with the concrete
/// `DioJellyfinSeriesService` connector so `feature_library` stays decoupled
/// from concrete connector implementations.
final Provider<JellyfinSeriesService> jellyfinLibrarySeriesServiceProvider =
    Provider<JellyfinSeriesService>(
      (Ref ref) => const UnconfiguredJellyfinSeriesService(),
    );
