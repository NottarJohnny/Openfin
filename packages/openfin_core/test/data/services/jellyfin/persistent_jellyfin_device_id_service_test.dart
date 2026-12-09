import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('PersistentJellyfinDeviceIdServiceTest', () {
    // Context: No Jellyfin DeviceId has been persisted in LocalKeyValueStore yet.
    // Expected result: Generates a new DeviceId once, persists it under OpenfinStorageKeys.jellyfinDeviceId, and returns the same ID on subsequent calls.
    test(
      'getOrCreateDeviceId_firstCall_generatesAndPersistsStableId',
      () async {
        final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
        int generatorInvocations = 0;
        final PersistentJellyfinDeviceIdService service =
            PersistentJellyfinDeviceIdService(
              keyValueStore: keyValueStore,
              deviceIdGenerator: () {
                generatorInvocations++;
                return 'generated-device-id-001';
              },
            );

        final ObjectResult<String> firstResult = await service
            .getOrCreateDeviceId(const GetOrCreateJellyfinDeviceIdRequest());
        final ObjectResult<String> secondResult = await service
            .getOrCreateDeviceId(const GetOrCreateJellyfinDeviceIdRequest());

        expect(firstResult.isSuccess, isTrue);
        expect(firstResult.data, 'generated-device-id-001');
        expect(secondResult.isSuccess, isTrue);
        expect(secondResult.data, 'generated-device-id-001');
        expect(generatorInvocations, 1);

        final String? stored = await keyValueStore.readString(
          OpenfinStorageKeys.jellyfinDeviceId,
        );
        expect(stored, 'generated-device-id-001');
      },
    );

    // Context: A Jellyfin DeviceId is already persisted in LocalKeyValueStore from a previous session.
    // Expected result: Returns the persisted DeviceId without invoking the generator.
    test('getOrCreateDeviceId_existingStoredId_returnsPersistedId', () async {
      final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
      await keyValueStore.writeString(
        OpenfinStorageKeys.jellyfinDeviceId,
        'persisted-device-id-xyz',
      );
      int generatorInvocations = 0;
      final PersistentJellyfinDeviceIdService service =
          PersistentJellyfinDeviceIdService(
            keyValueStore: keyValueStore,
            deviceIdGenerator: () {
              generatorInvocations++;
              return 'should-not-be-used';
            },
          );

      final ObjectResult<String> result = await service.getOrCreateDeviceId(
        const GetOrCreateJellyfinDeviceIdRequest(),
      );

      expect(result.isSuccess, isTrue);
      expect(result.data, 'persisted-device-id-xyz');
      expect(generatorInvocations, 0);
    });

    // Context: PersistentJellyfinDeviceIdService uses its default pure-Dart Random.secure() UUID v4 generator.
    // Expected result: Produces a valid RFC 4122 version 4 UUID string and persists it.
    test('getOrCreateDeviceId_defaultGenerator_producesValidUuidV4', () async {
      final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
      final PersistentJellyfinDeviceIdService service =
          PersistentJellyfinDeviceIdService(keyValueStore: keyValueStore);

      final ObjectResult<String> result = await service.getOrCreateDeviceId(
        const GetOrCreateJellyfinDeviceIdRequest(),
      );

      expect(result.isSuccess, isTrue);
      final String? deviceId = result.data;
      expect(deviceId, isNotNull);
      final RegExp uuidV4Pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(uuidV4Pattern.hasMatch(deviceId!), isTrue);
    });
  });
}
