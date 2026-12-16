import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/secure_key_value_store_provider.dart';

/// Riverpod provider exposing [WireguardProfileVaultService] backed strictly by
/// [secureKeyValueStoreProvider] so Curve25519 private keys and pre-shared keys
/// never touch cleartext storage.
final Provider<WireguardProfileVaultService>
wireguardProfileVaultServiceProvider = Provider<WireguardProfileVaultService>((
  Ref ref,
) {
  final SecureKeyValueStore secureKeyValueStore = ref.watch(
    secureKeyValueStoreProvider,
  );
  return EncryptedWireguardProfileVaultService(
    secureKeyValueStore: secureKeyValueStore,
  );
});
