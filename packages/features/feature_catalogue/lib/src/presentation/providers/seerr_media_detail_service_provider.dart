import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [SeerrMediaDetailService].
///
/// Defaults to [UnconfiguredSeerrMediaDetailService] so `feature_catalogue`
/// remains completely decoupled from `openfin_connector_seerr`; the app shell
/// composition root overrides this with `DioSeerrMediaDetailService`.
final Provider<SeerrMediaDetailService> seerrMediaDetailServiceProvider =
    Provider<SeerrMediaDetailService>((Ref ref) {
      return const UnconfiguredSeerrMediaDetailService();
    });
