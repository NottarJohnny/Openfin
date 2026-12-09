import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider exposing the active [SeerrConnectionService].
///
/// Defaults to [UnconfiguredSeerrConnectionService] so `feature_settings`
/// remains decoupled from concrete HTTP connector packages. The composition
/// root (`apps/openfin_mobile`) overrides this provider with
/// `DioSeerrConnectionService` at startup.
final Provider<SeerrConnectionService> seerrConnectionServiceProvider =
    Provider<SeerrConnectionService>(
      (Ref ref) => const UnconfiguredSeerrConnectionService(),
    );
