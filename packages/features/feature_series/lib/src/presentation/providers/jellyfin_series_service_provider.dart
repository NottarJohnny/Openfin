import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Dependency-injection provider supplying the active [JellyfinSeriesService]
/// implementation.
///
/// Defaults to [UnconfiguredJellyfinSeriesService] so isolated widget trees
/// and unit tests fail gracefully without requiring a live connector; app
/// composition roots override this provider with `DioJellyfinSeriesService`.
final Provider<JellyfinSeriesService> jellyfinSeriesServiceProvider =
    Provider<JellyfinSeriesService>(
      (Ref ref) => const UnconfiguredJellyfinSeriesService(),
    );
