import '../../../domain/constants/openfin_error_codes.dart';
import '../../../domain/constants/openfin_error_localization_keys.dart';
import '../../../domain/models/network/imported_wireguard_config_payload.dart';
import '../../../domain/requests/network/pick_wireguard_config_file_request.dart';
import '../../../domain/requests/network/scan_wireguard_qr_code_request.dart';
import '../../../domain/results/object_result.dart';
import '../../../domain/results/openfin_error.dart';
import '../../../domain/services/network/wireguard_profile_import_service.dart';

/// Default platform-agnostic [WireguardProfileImportService] reporting no
/// camera QR capability (`canScanQrCode: false`) when no host platform adapter
/// is injected.
final class UnsupportedWireguardProfileImportService
    implements WireguardProfileImportService {
  /// Creates a stateless [UnsupportedWireguardProfileImportService].
  const UnsupportedWireguardProfileImportService();

  @override
  bool get canScanQrCode => false;

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> pickConfigurationFile(
    PickWireguardConfigFileRequest request,
  ) async {
    return ObjectResult<ImportedWireguardConfigPayload>.failure(
      actionType: request.actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.wireguardImportFailed,
        localizationKey: OpenfinErrorLocalizationKeys.wireguardImportFailed,
        technicalMessage:
            'File picker import service is not wired in this composition '
            'scope.',
      ),
    );
  }

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> scanQrCode(
    ScanWireguardQrCodeRequest request,
  ) async {
    return ObjectResult<ImportedWireguardConfigPayload>.failure(
      actionType: request.actionType,
      error: const OpenfinError(
        code: OpenfinErrorCodes.wireguardQrScannerUnavailable,
        localizationKey:
            OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
        technicalMessage:
            'Camera QR scanner is unavailable on this device or platform.',
      ),
    );
  }
}
