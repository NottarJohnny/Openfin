import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Dependency-injection provider supplying the active [JellyfinMoviesService]
/// implementation.
///
/// Defaults to [UnconfiguredJellyfinMoviesService] so isolated widget trees
/// and unit tests fail gracefully without requiring a live connector; app
/// composition roots override this provider with `DioJellyfinMoviesService`.
final Provider<JellyfinMoviesService> jellyfinMoviesServiceProvider =
    Provider<JellyfinMoviesService>(
      (Ref ref) => const UnconfiguredJellyfinMoviesService(),
    );
