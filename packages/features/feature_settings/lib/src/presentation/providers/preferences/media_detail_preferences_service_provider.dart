import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/local_key_value_store_provider.dart';

/// Riverpod provider supplying the active [MediaDetailPreferencesService]
/// backed by [localKeyValueStoreProvider].
final Provider<MediaDetailPreferencesService>
mediaDetailPreferencesServiceProvider = Provider<MediaDetailPreferencesService>(
  (Ref ref) {
    final LocalKeyValueStore keyValueStore = ref.watch(
      localKeyValueStoreProvider,
    );
    return PersistentMediaDetailPreferencesService(
      keyValueStore: keyValueStore,
    );
  },
);
