import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/data/mobile_wireguard_profile_import_service.dart';

void main() {
  group('MobileWireguardProfileImportServiceTest', () {
    // Context: MobileWireguardProfileImportService runs on an Android host whose QR scanner dialog signals onScannerUnavailable (for example camera-less Android TV).
    // Expected result: scanQrCode returns wireguardQrScannerUnavailable, flips canScanQrCode to false, and skips launching the dialog on subsequent calls.
    testWidgets(
      'scanQrCode_scannerUnavailableSignaled_returnsUnavailableAndDisablesCanScanQrCode',
      (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          late BuildContext activeContext;
          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (BuildContext context) {
                  activeContext = context;
                  return const Scaffold(body: SizedBox.shrink());
                },
              ),
            ),
          );

          int launcherInvocationCount = 0;
          final MobileWireguardProfileImportService importService =
              MobileWireguardProfileImportService(
                navigatorContextResolver: () => activeContext,
                qrScannerDialogLauncher:
                    ({
                      required BuildContext context,
                      VoidCallback? onPermissionDenied,
                      VoidCallback? onScannerUnavailable,
                    }) async {
                      launcherInvocationCount++;
                      onScannerUnavailable?.call();
                      return null;
                    },
              );

          expect(importService.canScanQrCode, isTrue);

          final ObjectResult<ImportedWireguardConfigPayload> firstScanResult =
              await importService.scanQrCode(
                const ScanWireguardQrCodeRequest(),
              );

          expect(firstScanResult.isFailure, isTrue);
          expect(firstScanResult.status, ResultStatus.validationError);
          expect(
            firstScanResult.error?.code,
            OpenfinErrorCodes.wireguardQrScannerUnavailable,
          );
          expect(importService.canScanQrCode, isFalse);
          expect(launcherInvocationCount, 1);

          final ObjectResult<ImportedWireguardConfigPayload> secondScanResult =
              await importService.scanQrCode(
                const ScanWireguardQrCodeRequest(),
              );
          expect(secondScanResult.isFailure, isTrue);
          expect(
            secondScanResult.error?.code,
            OpenfinErrorCodes.wireguardQrScannerUnavailable,
          );
          expect(launcherInvocationCount, 1);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );

    // Context: MobileWireguardProfileImportService runs on an Android host where the user denies OS camera permission in the QR scanner dialog.
    // Expected result: scanQrCode returns wireguardCameraPermissionDenied while preserving canScanQrCode as true for subsequent retries.
    testWidgets(
      'scanQrCode_permissionDeniedSignaled_returnsPermissionDeniedAndKeepsCanScanQrCodeEnabled',
      (WidgetTester tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          late BuildContext activeContext;
          await tester.pumpWidget(
            MaterialApp(
              home: Builder(
                builder: (BuildContext context) {
                  activeContext = context;
                  return const Scaffold(body: SizedBox.shrink());
                },
              ),
            ),
          );

          final MobileWireguardProfileImportService importService =
              MobileWireguardProfileImportService(
                navigatorContextResolver: () => activeContext,
                qrScannerDialogLauncher:
                    ({
                      required BuildContext context,
                      VoidCallback? onPermissionDenied,
                      VoidCallback? onScannerUnavailable,
                    }) async {
                      onPermissionDenied?.call();
                      return null;
                    },
              );

          expect(importService.canScanQrCode, isTrue);

          final ObjectResult<ImportedWireguardConfigPayload> scanResult =
              await importService.scanQrCode(
                const ScanWireguardQrCodeRequest(),
              );

          expect(scanResult.isFailure, isTrue);
          expect(scanResult.status, ResultStatus.unauthorized);
          expect(
            scanResult.error?.code,
            OpenfinErrorCodes.wireguardCameraPermissionDenied,
          );
          expect(importService.canScanQrCode, isTrue);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  });
}
