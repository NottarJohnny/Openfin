import '../../models/network/imported_wireguard_config_payload.dart';
import '../../models/network/wireguard_import_method.dart';
import '../../requests/network/pick_wireguard_config_file_request.dart';
import '../../requests/network/scan_wireguard_qr_code_request.dart';
import '../../results/object_result.dart';

/// Pure-Dart platform abstraction for picking a `.conf` file into memory,
/// scanning WireGuard QR codes on camera-equipped mobile devices, and
/// declaring the set of WireGuard onboarding methods supported by the active
/// host platform.
///
/// Keeps `feature_settings` 100% decoupled from `file_picker` and
/// `mobile_scanner` platform plugins while exposing a clean capability seam
/// for future phone-assisted TV onboarding (Lot 2 / Issue #62).
abstract interface class WireguardProfileImportService {
  /// Returns `true` when the current host platform supports picking a `.conf`
  /// file via an OS document picker (`false` on Android TV / Fire TV).
  bool get canPickConfigurationFile;

  /// Returns `true` when the current host platform supports camera QR code
  /// scanning (`false` on Android TV, Desktop, Web, or camera-less devices).
  bool get canScanQrCode;

  /// Unmodifiable set of [WireguardImportMethod] options supported by the
  /// active platform composition root.
  Set<WireguardImportMethod> get supportedImportMethods;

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
