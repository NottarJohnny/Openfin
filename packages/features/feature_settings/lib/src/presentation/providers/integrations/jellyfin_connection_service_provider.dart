import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider exposing the active [JellyfinConnectionService].
///
/// Defaults to [UnconfiguredJellyfinConnectionService] so `feature_settings`
/// remains decoupled from concrete HTTP connector packages. The composition
/// root (`apps/openfin_mobile`) overrides this provider with
/// `DioJellyfinConnectionService` at startup.
final Provider<JellyfinConnectionService> jellyfinConnectionServiceProvider =
    Provider<JellyfinConnectionService>(
      (Ref ref) => const UnconfiguredJellyfinConnectionService(),
    );
