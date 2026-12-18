import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/local_key_value_store_provider.dart';
import '../storage/secure_key_value_store_provider.dart';

/// Riverpod provider exposing [NetworkTransportPreferencesService] backed by
/// [localKeyValueStoreProvider] with fail-closed corruption checks against
/// [secureKeyValueStoreProvider].
final Provider<NetworkTransportPreferencesService>
networkTransportPreferencesServiceProvider =
    Provider<NetworkTransportPreferencesService>((Ref ref) {
      final LocalKeyValueStore localStore = ref.watch(
        localKeyValueStoreProvider,
      );
      final SecureKeyValueStore secureStore = ref.watch(
        secureKeyValueStoreProvider,
      );
      return PersistentNetworkTransportPreferencesService(
        keyValueStore: localStore,
        secureKeyValueStore: secureStore,
      );
    });
