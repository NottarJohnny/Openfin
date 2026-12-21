import 'package:openfin_core/openfin_core.dart';

/// Deterministic [WireguardProfileImportService] test double simulating `.conf`
/// file picking and camera QR scanning availability in `feature_settings` tests.
final class FakeWireguardProfileImportService
    implements WireguardProfileImportService {
  /// Creates a [FakeWireguardProfileImportService].
  FakeWireguardProfileImportService({
    this.canPickConfigurationFile = true,
    this.canScanQrCode = false,
    Set<WireguardImportMethod>? supportedImportMethods,
    this.nextPickedFileResult,
    this.nextScannedQrResult,
  }) : _supportedImportMethods = supportedImportMethods;

  @override
  bool canPickConfigurationFile;

  @override
  bool canScanQrCode;

  final Set<WireguardImportMethod>? _supportedImportMethods;

  @override
  Set<WireguardImportMethod> get supportedImportMethods =>
      _supportedImportMethods ??
      <WireguardImportMethod>{
        if (canPickConfigurationFile) WireguardImportMethod.configFile,
        WireguardImportMethod.pasteConfig,
        WireguardImportMethod.qrCode,
        WireguardImportMethod.manualEntry,
      };

  /// Optional result returned by [pickConfigurationFile].
  ObjectResult<ImportedWireguardConfigPayload>? nextPickedFileResult;

  /// Optional result returned by [scanQrCode].
  ObjectResult<ImportedWireguardConfigPayload>? nextScannedQrResult;

  /// Number of [pickConfigurationFile] invocations recorded.
  int pickFileCallCount = 0;

  /// Number of [scanQrCode] invocations recorded.
  int scanQrCallCount = 0;

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> pickConfigurationFile(
    PickWireguardConfigFileRequest pickRequest,
  ) async {
    pickFileCallCount++;
    return nextPickedFileResult ??
        ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: pickRequest.actionType,
          status: ResultStatus.cancelled,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardImportCancelled,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardImportCancelled,
            technicalMessage: 'File picker cancelled in test.',
          ),
        );
  }

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> scanQrCode(
    ScanWireguardQrCodeRequest scanRequest,
  ) async {
    scanQrCallCount++;
    return nextScannedQrResult ??
        ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: scanRequest.actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardQrScannerUnavailable,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
            technicalMessage: 'QR scanner unavailable in test.',
          ),
        );
  }
}
