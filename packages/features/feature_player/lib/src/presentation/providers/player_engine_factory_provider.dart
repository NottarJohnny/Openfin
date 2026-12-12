import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [OpenfinPlayerEngineFactory].
///
/// Defaults to [UnconfiguredOpenfinPlayerEngineFactory] and is overridden in
/// `apps/openfin_mobile` with `MediaKitPlayerEngineFactory`.
final Provider<OpenfinPlayerEngineFactory> playerEngineFactoryProvider =
    Provider<OpenfinPlayerEngineFactory>(
      (Ref ref) => const UnconfiguredOpenfinPlayerEngineFactory(),
    );
