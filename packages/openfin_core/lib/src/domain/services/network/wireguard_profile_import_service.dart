import '../../models/network/imported_wireguard_config_payload.dart';
import '../../requests/network/pick_wireguard_config_file_request.dart';
import '../../requests/network/scan_wireguard_qr_code_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart platform abstraction for picking a `.conf` file into memory and
/// scanning WireGuard QR codes on camera-equipped mobile devices.
///
/// Keeps `feature_settings` 100% decoupled from `file_picker` and
/// `mobile_scanner` platform plugins.
abstract interface class WireguardProfileImportService {
  /// Returns `true` when the current host platform supports camera QR code
  /// scanning (`false` on Android TV, Desktop, Web, or camera-less devices).
  bool get canScanQrCode;

  /// Picks a `.conf` file directly into memory, deletes any transient platform
  /// picker cache file, and returns [ImportedWireguardConfigPayload].
  Future<ObjectResult<ImportedWireguardConfigPayload>> pickConfigurationFile(
    PickWireguardConfigFileRequest request,
  );

  /// Launches the platform camera QR scanner overlay and returns the decoded
  /// WireGuard `.conf` string in memory.
  Future<ObjectResult<ImportedWireguardConfigPayload>> scanQrCode(
    ScanWireguardQrCodeRequest request,
  );
}
