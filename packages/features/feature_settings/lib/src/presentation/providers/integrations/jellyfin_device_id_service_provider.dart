import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/local_key_value_store_provider.dart';

/// Riverpod provider exposing [JellyfinDeviceIdService] backed by
/// [localKeyValueStoreProvider].
///
/// Stores the non-sensitive per-installation Jellyfin `DeviceId` separately
/// from encrypted session credentials so clearing the vault on Disconnect or
/// re-authenticating after `401` token expiry reuses the same device entry on
/// the Jellyfin server.
final Provider<JellyfinDeviceIdService> jellyfinDeviceIdServiceProvider =
    Provider<JellyfinDeviceIdService>((Ref ref) {
      final LocalKeyValueStore localStore = ref.watch(
        localKeyValueStoreProvider,
      );
      return PersistentJellyfinDeviceIdService(keyValueStore: localStore);
    });
