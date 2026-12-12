import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'player_engine_factory_provider.dart';

/// Overridable Riverpod provider supplying the [OpenfinPlayerEngineFactory]
/// dedicated to fullscreen **Watch Trailer** playback (`/trailer`).
///
/// Defaults to [playerEngineFactoryProvider] so existing widget/unit tests that
/// override only [playerEngineFactoryProvider] keep working automatically,
/// while the composition root (`apps/openfin_mobile`) overrides this provider
/// with `HybridTrailerPlayerEngineFactory` (YouTube IFrame + `libmpv`).
final Provider<OpenfinPlayerEngineFactory> trailerPlayerEngineFactoryProvider =
    Provider<OpenfinPlayerEngineFactory>(
      (Ref ref) => ref.watch(playerEngineFactoryProvider),
    );
