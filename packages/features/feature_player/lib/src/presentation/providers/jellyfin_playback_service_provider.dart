import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [JellyfinPlaybackService].
///
/// Defaults to [UnconfiguredJellyfinPlaybackService] and is overridden in
/// `apps/openfin_mobile` with `DioJellyfinPlaybackService`.
final Provider<JellyfinPlaybackService> jellyfinPlaybackServiceProvider =
    Provider<JellyfinPlaybackService>(
      (Ref ref) => const UnconfiguredJellyfinPlaybackService(),
    );
