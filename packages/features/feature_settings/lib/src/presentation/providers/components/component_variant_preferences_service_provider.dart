import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/local_key_value_store_provider.dart';

/// Riverpod provider supplying the [ComponentVariantPreferencesService] backed
/// by [localKeyValueStoreProvider].
///
/// Overridden in `apps/openfin_mobile` so bootstrap pre-first-frame hydration
/// and runtime Settings mutations share the exact same service instance.
final Provider<ComponentVariantPreferencesService>
componentVariantPreferencesServiceProvider =
    Provider<ComponentVariantPreferencesService>((Ref ref) {
      final LocalKeyValueStore keyValueStore = ref.watch(
        localKeyValueStoreProvider,
      );
      return PersistentComponentVariantPreferencesService(
        keyValueStore: keyValueStore,
      );
    });
