import '../../requests/jellyfin/get_or_create_jellyfin_device_id_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain contract providing a stable per-installation Jellyfin
/// `DeviceId` persisted across reconnects and re-authentications.
///
/// Reusing the same `DeviceId` ensures re-signing in after token expiry or
/// explicit disconnect updates Openfin's existing device record on the Jellyfin
/// server instead of creating orphaned device entries.
abstract interface class JellyfinDeviceIdService {
  /// Returns the persisted stable installation `DeviceId`, generating and
  /// persisting a new identifier if none has been stored yet.
  Future<ObjectResult<String>> getOrCreateDeviceId(
    GetOrCreateJellyfinDeviceIdRequest request,
  );
}
