import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'secure_key_value_store_provider.dart';

/// Riverpod provider exposing [ServerCredentialsVaultService] backed
/// exclusively by [secureKeyValueStoreProvider].
///
/// Keeps Jellyfin and Seerr session tokens isolated from one another and from
/// non-sensitive UI preferences stored in `localKeyValueStoreProvider`.
final Provider<ServerCredentialsVaultService>
serverCredentialsVaultServiceProvider = Provider<ServerCredentialsVaultService>(
  (Ref ref) {
    final SecureKeyValueStore secureKeyValueStore = ref.watch(
      secureKeyValueStoreProvider,
    );
    return EncryptedServerCredentialsVaultService(
      secureKeyValueStore: secureKeyValueStore,
    );
  },
);
