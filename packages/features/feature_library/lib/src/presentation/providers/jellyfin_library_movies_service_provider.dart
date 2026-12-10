import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active [JellyfinMoviesService] contract to
/// `feature_library`.
///
/// Defaults to [UnconfiguredJellyfinMoviesService] and is overridden in the
/// app composition root (`OpenfinMobileBootstrap`) with the concrete
/// `DioJellyfinMoviesService` connector so `feature_library` stays decoupled
/// from concrete connector implementations.
final Provider<JellyfinMoviesService> jellyfinLibraryMoviesServiceProvider =
    Provider<JellyfinMoviesService>(
      (Ref ref) => const UnconfiguredJellyfinMoviesService(),
    );
