import 'dart:convert';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('ServerCredentialsVaultServiceProviderTest', () {
    const JellyfinSessionCredentials jellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'server-1',
          userId: 'user-1',
          deviceId: 'device-1',
          username: 'alice',
          accessToken: 'jellyfin-secret-token',
        );
    const SeerrSessionCredentials seerrCredentials = SeerrSessionCredentials(
      serverUrl: 'https://seerr.example.com',
      authMode: SeerrAuthMode.jellyfin,
      userId: 'user-7',
      username: 'alice',
      sessionCredential: 'seerr-secret-cookie',
    );

    ProviderContainer createContainer({
      required InMemoryKeyValueStore localStore,
      required InMemorySecureKeyValueStore secureStore,
    }) {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(localStore),
          secureKeyValueStoreProvider.overrideWithValue(secureStore),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    Future<void> saveBothCredentials(ProviderContainer container) async {
      final ServerCredentialsVaultService vault = container.read(
        serverCredentialsVaultServiceProvider,
      );
      await vault.saveJellyfinCredentials(
        const SaveJellyfinCredentialsRequest(credentials: jellyfinCredentials),
      );
      await vault.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: seerrCredentials),
      );
    }

    Future<void> expectCredentialsIntact(ProviderContainer container) async {
      final ServerCredentialsVaultService vault = container.read(
        serverCredentialsVaultServiceProvider,
      );
      final ObjectResult<JellyfinSessionCredentials?> jellyfinResult =
          await vault.getJellyfinCredentials(
            const GetJellyfinCredentialsRequest(),
          );
      final ObjectResult<SeerrSessionCredentials?> seerrResult = await vault
          .getSeerrCredentials(const GetSeerrCredentialsRequest());
      expect(jellyfinResult.data, jellyfinCredentials);
      expect(seerrResult.data, seerrCredentials);
    }

    // Context: The provider is read with default overrides (no composition root).
    // Expected result: It exposes an EncryptedServerCredentialsVaultService backed by an in-memory secure store that round-trips credentials.
    test(
      'serverCredentialsVaultServiceProvider_defaultOverrides_exposesWorkingVault',
      () async {
        final ProviderContainer container = ProviderContainer();
        addTearDown(container.dispose);

        final ServerCredentialsVaultService vault = container.read(
          serverCredentialsVaultServiceProvider,
        );
        await saveBothCredentials(container);

        expect(vault, isA<EncryptedServerCredentialsVaultService>());
        await expectCredentialsIntact(container);
      },
    );

    // Context: Both credentials are saved, then Appearance, Language, and Feature Flags are changed and reset.
    // Expected result: Encrypted Jellyfin and Seerr credentials stay untouched through every preference reset.
    test('resetPreferences_savedCredentials_leavesVaultUntouched', () async {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final ProviderContainer container = createContainer(
        localStore: localStore,
        secureStore: secureStore,
      );
      await saveBothCredentials(container);
      final String? jellyfinPayload = await secureStore.readSecret(
        OpenfinSecureStorageKeys.jellyfinSessionCredentials,
      );
      final String? seerrPayload = await secureStore.readSecret(
        OpenfinSecureStorageKeys.seerrSessionCredentials,
      );

      await container
          .read(themePreferencesProvider.notifier)
          .updateThemeMode(OpenfinThemeMode.light);
      await container
          .read(languagePreferenceProvider.notifier)
          .updateLanguagePreference(OpenfinLanguagePreference.french);
      await container
          .read(featureFlagsProvider.notifier)
          .setFlag(flagId: FeatureFlagIds.moduleLibrary, isEnabled: false);
      expect(
        await localStore.readString(OpenfinStorageKeys.themePreferences),
        isNotNull,
      );

      await container.read(themePreferencesProvider.notifier).resetToDefaults();
      await container.read(languagePreferenceProvider.notifier).resetToSystem();
      await container.read(featureFlagsProvider.notifier).resetToDefaults();

      expect(
        await secureStore.readSecret(
          OpenfinSecureStorageKeys.jellyfinSessionCredentials,
        ),
        jellyfinPayload,
      );
      expect(
        await secureStore.readSecret(
          OpenfinSecureStorageKeys.seerrSessionCredentials,
        ),
        seerrPayload,
      );
      await expectCredentialsIntact(container);
    });

    // Context: Preferences are saved and then vault credentials are saved and cleared, with both stores inspected.
    // Expected result: Vault operations never touch preference storage (and vice versa), and no secret or vault key ever enters LocalKeyValueStore.
    test(
      'vaultOperations_preferencesPersisted_leavesPreferencesUntouchedAndLocalStoreSecretFree',
      () async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
        );
        await container
            .read(themePreferencesProvider.notifier)
            .updateThemeMode(OpenfinThemeMode.dark);
        await container
            .read(languagePreferenceProvider.notifier)
            .updateLanguagePreference(OpenfinLanguagePreference.english);
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(flagId: FeatureFlagIds.moduleLibrary, isEnabled: false);
        final Map<String, String?> preferencesBefore = <String, String?>{
          for (final String key in <String>[
            OpenfinStorageKeys.themePreferences,
            OpenfinStorageKeys.languagePreference,
            OpenfinStorageKeys.featureFlags,
          ])
            key: await localStore.readString(key),
        };

        await saveBothCredentials(container);
        final ServerCredentialsVaultService vault = container.read(
          serverCredentialsVaultServiceProvider,
        );
        await vault.clearJellyfinCredentials(
          const ClearJellyfinCredentialsRequest(),
        );
        await vault.clearSeerrCredentials(const ClearSeerrCredentialsRequest());
        await saveBothCredentials(container);

        for (final MapEntry<String, String?> before
            in preferencesBefore.entries) {
          expect(await localStore.readString(before.key), before.value);
        }
        expect(
          await localStore.readString(
            OpenfinSecureStorageKeys.jellyfinSessionCredentials,
          ),
          isNull,
        );
        expect(
          await localStore.readString(
            OpenfinSecureStorageKeys.seerrSessionCredentials,
          ),
          isNull,
        );
        final String serializedPreferences = jsonEncode(preferencesBefore);
        expect(serializedPreferences, isNot(contains('jellyfin-secret-token')));
        expect(serializedPreferences, isNot(contains('seerr-secret-cookie')));
        await expectCredentialsIntact(container);
      },
    );
  });
}
