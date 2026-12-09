import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active [SecureKeyValueStore] used to
/// persist encrypted server authentication secrets (Jellyfin and Seerr session
/// credentials).
///
/// Strictly separated from `localKeyValueStoreProvider` so secrets never enter
/// cleartext preference storage. Defaults to an isolated
/// [InMemorySecureKeyValueStore] for headless unit/widget tests; application
/// shells override this provider in `ProviderScope` with an OS-encrypted store
/// (such as `FlutterSecureStorageKeyValueStore`).
final Provider<SecureKeyValueStore> secureKeyValueStoreProvider =
    Provider<SecureKeyValueStore>((Ref ref) {
      return InMemorySecureKeyValueStore();
    });
