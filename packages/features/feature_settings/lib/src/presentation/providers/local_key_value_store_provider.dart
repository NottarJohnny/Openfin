import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active [LocalKeyValueStore] used to persist
/// non-sensitive local preferences (feature flags, language, theme).
///
/// Defaults to an offline [InMemoryKeyValueStore]; app shells override this
/// provider in `ProviderScope` with a platform-backed store (such as
/// `SharedPreferencesKeyValueStore`).
final Provider<LocalKeyValueStore> localKeyValueStoreProvider =
    Provider<LocalKeyValueStore>((Ref ref) {
      return InMemoryKeyValueStore();
    });
