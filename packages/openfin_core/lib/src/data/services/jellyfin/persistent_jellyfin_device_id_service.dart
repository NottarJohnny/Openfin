import 'dart:math';

import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/constants/openfin_storage_keys.dart';
import '../../../domain/requests/jellyfin/get_or_create_jellyfin_device_id_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/jellyfin/jellyfin_device_id_service.dart';
import '../../../domain/services/storage/local_key_value_store.dart';

/// Signature for generating a fresh installation Jellyfin `DeviceId`.
typedef JellyfinDeviceIdGenerator = String Function();

/// [JellyfinDeviceIdService] implementation that persists a stable
/// per-installation UUID v4 `DeviceId` in [LocalKeyValueStore] under
/// [OpenfinStorageKeys.jellyfinDeviceId].
///
/// ### Why `LocalKeyValueStore` Instead of `SecureKeyValueStore`
/// A Jellyfin `DeviceId` is a non-sensitive client installation identifier (not
/// a secret or credential). Storing it in [LocalKeyValueStore] ensures that
/// clearing encrypted credentials during an explicit Disconnect or after `401`
/// token revocation preserves the same `DeviceId`, so re-authenticating updates
/// Openfin's existing device record on the Jellyfin server instead of leaving
/// orphaned device entries.
final class PersistentJellyfinDeviceIdService
    implements JellyfinDeviceIdService {
  /// Creates a [PersistentJellyfinDeviceIdService] backed by [keyValueStore].
  ///
  /// Supply [deviceIdGenerator] in tests to produce deterministic IDs; by
  /// default, RFC 4122 UUID v4 values are generated via [Random.secure].
  PersistentJellyfinDeviceIdService({
    required LocalKeyValueStore keyValueStore,
    JellyfinDeviceIdGenerator? deviceIdGenerator,
  }) : _keyValueStore = keyValueStore,
       _deviceIdGenerator = deviceIdGenerator ?? _generateUuidV4;

  final LocalKeyValueStore _keyValueStore;
  final JellyfinDeviceIdGenerator _deviceIdGenerator;

  String? _cachedDeviceId;

  @override
  Future<ObjectResult<String>> getOrCreateDeviceId(
    GetOrCreateJellyfinDeviceIdRequest request,
  ) async {
    final String? cachedValue = _cachedDeviceId;
    if (cachedValue != null && cachedValue.isNotEmpty) {
      return ObjectResult<String>.success(
        actionType: request.actionType,
        data: cachedValue,
      );
    }

    try {
      final String? storedValue = await _keyValueStore.readString(
        OpenfinStorageKeys.jellyfinDeviceId,
      );
      final String trimmedStoredValue = storedValue?.trim() ?? '';
      if (trimmedStoredValue.isNotEmpty) {
        _cachedDeviceId = trimmedStoredValue;
        return ObjectResult<String>.success(
          actionType: request.actionType,
          data: trimmedStoredValue,
        );
      }
    } catch (error, stackTrace) {
      return ObjectResult<String>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageCorrupted,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageCorrupted,
          technicalMessage:
              'Failed to read persisted Jellyfin DeviceId from local storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }

    final String generatedDeviceId = _deviceIdGenerator().trim();
    if (generatedDeviceId.isEmpty) {
      return ObjectResult<String>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.unexpected,
          localizationKey: OpenfinErrorLocalizationKeys.unexpected,
          technicalMessage:
              'Jellyfin DeviceId generator returned an empty identifier.',
        ),
      );
    }

    try {
      await _keyValueStore.writeString(
        OpenfinStorageKeys.jellyfinDeviceId,
        generatedDeviceId,
      );
      _cachedDeviceId = generatedDeviceId;
      return ObjectResult<String>.success(
        actionType: request.actionType,
        data: generatedDeviceId,
      );
    } catch (error, stackTrace) {
      return ObjectResult<String>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.preferencesStorageWriteFailed,
          localizationKey:
              OpenfinErrorLocalizationKeys.preferencesStorageWriteFailed,
          technicalMessage:
              'Failed to persist generated Jellyfin DeviceId in local storage.',
          cause: error,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Generates a cryptographically random RFC 4122 version 4 UUID string
  /// (`xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx`) using pure-Dart `Random.secure()`.
  static String _generateUuidV4() {
    final Random secureRandom = Random.secure();
    final List<int> bytes = List<int>.generate(
      16,
      (_) => secureRandom.nextInt(256),
      growable: false,
    );

    // RFC 4122 Section 4.4: set the four most significant bits of byte 6 to
    // `0100` (version 4) and the two most significant bits of byte 8 to `10`
    // (RFC 4122 variant).
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final StringBuffer buffer = StringBuffer();
    for (int index = 0; index < bytes.length; index++) {
      if (index == 4 || index == 6 || index == 8 || index == 10) {
        buffer.write('-');
      }
      buffer.write(bytes[index].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
