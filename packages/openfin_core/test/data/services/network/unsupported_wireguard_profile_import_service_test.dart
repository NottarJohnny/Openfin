import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('UnsupportedWireguardProfileImportServiceTest', () {
    const UnsupportedWireguardProfileImportService service =
        UnsupportedWireguardProfileImportService();

    // Context: UnsupportedWireguardProfileImportService is queried for platform-supported WireGuard onboarding methods (such as on Android TV).
    // Expected result: Exposes strictly pasteConfig and manualEntry, excluding configFile and qrCode.
    test('supportedImportMethods_returnsPasteAndManualOnly', () {
      expect(service.supportedImportMethods, const <WireguardImportMethod>{
        WireguardImportMethod.pasteConfig,
        WireguardImportMethod.manualEntry,
      });
      expect(
        service.supportedImportMethods.contains(
          WireguardImportMethod.configFile,
        ),
        isFalse,
      );
      expect(
        service.supportedImportMethods.contains(WireguardImportMethod.qrCode),
        isFalse,
      );
    });

    // Context: UnsupportedWireguardProfileImportService is queried for file picker and camera QR capabilities.
    // Expected result: Both canPickConfigurationFile and canScanQrCode return false.
    test('canPickConfigurationFile_returnsFalse', () {
      expect(service.canPickConfigurationFile, isFalse);
      expect(service.canScanQrCode, isFalse);
    });

    // Context: Caller programmatically invokes pickConfigurationFile on UnsupportedWireguardProfileImportService.
    // Expected result: Returns a structured failure ObjectResult with wireguardImportFailed without throwing.
    test('pickConfigurationFile_returnsFailureWithoutThrowing', () async {
      final ObjectResult<ImportedWireguardConfigPayload> result = await service
          .pickConfigurationFile(const PickWireguardConfigFileRequest());

      expect(result.isFailure, isTrue);
      expect(result.data, isNull);
      expect(result.error?.code, OpenfinErrorCodes.wireguardImportFailed);
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.wireguardImportFailed,
      );
    });

    // Context: Caller programmatically invokes scanQrCode on UnsupportedWireguardProfileImportService.
    // Expected result: Returns a structured failure ObjectResult with wireguardQrScannerUnavailable without throwing.
    test('scanQrCode_returnsFailureWithoutThrowing', () async {
      final ObjectResult<ImportedWireguardConfigPayload> result = await service
          .scanQrCode(const ScanWireguardQrCodeRequest());

      expect(result.isFailure, isTrue);
      expect(result.data, isNull);
      expect(
        result.error?.code,
        OpenfinErrorCodes.wireguardQrScannerUnavailable,
      );
      expect(
        result.error?.localizationKey,
        OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
      );
    });
  });
}
