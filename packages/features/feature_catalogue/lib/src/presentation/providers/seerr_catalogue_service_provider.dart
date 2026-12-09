import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Dependency-injection provider exposing the active [SeerrCatalogueService].
///
/// Defaults to [UnconfiguredSeerrCatalogueService] so isolated widget tests
/// never perform live network I/O. The mobile/desktop composition root
/// overrides this provider with `DioSeerrCatalogueService`.
final Provider<SeerrCatalogueService> seerrCatalogueServiceProvider =
    Provider<SeerrCatalogueService>((Ref ref) {
      return const UnconfiguredSeerrCatalogueService();
    });
