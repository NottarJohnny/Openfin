import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [JellyfinMediaDetailService].
///
/// Defaults to [UnconfiguredJellyfinMediaDetailService] so `feature_library`
/// remains completely decoupled from `openfin_connector_jellyfin`; the app
/// shell composition root overrides this with `DioJellyfinMediaDetailService`.
final Provider<JellyfinMediaDetailService> jellyfinMediaDetailServiceProvider =
    Provider<JellyfinMediaDetailService>((Ref ref) {
      return const UnconfiguredJellyfinMediaDetailService();
    });
