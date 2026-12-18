import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/presentation/widgets/wireguard_qr_scanner_dialog_widget.dart';

import '../../support/fake_mobile_scanner_platform.dart';

void main() {
  group('WireguardQrScannerDialogWidgetTest', () {
    late MobileScannerPlatform previousPlatform;

    setUp(() {
      previousPlatform = MobileScannerPlatform.instance;
      MobileScannerController.resetPlatformSessionOwner();
    });

    tearDown(() {
      MobileScannerController.resetPlatformSessionOwner();
      MobileScannerPlatform.instance = previousPlatform;
    });

    Widget buildHarness({
      VoidCallback? onPermissionDenied,
      VoidCallback? onScannerUnavailable,
      Locale locale = const Locale('en'),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MaterialApp(
        theme: darkTheme,
        locale: locale,
        supportedLocales: OpenfinMobileLocalizations.supportedLocales,
        localizationsDelegates:
            OpenfinMobileLocalizations.localizationsDelegates,
        home: Scaffold(
          body: WireguardQrScannerDialogWidget(
            onPermissionDenied: onPermissionDenied,
            onScannerUnavailable: onScannerUnavailable,
          ),
        ),
      );
    }

    // Context: MobileScanner fails with MobileScannerErrorCode.permissionDenied inside WireguardQrScannerDialogWidget.
    // Expected result: Renders permission-denied danger banner copy, invokes onPermissionDenied once without invoking onScannerUnavailable, and honors <= 2 BackdropFilter budget.
    testWidgets(
      'build_permissionDeniedError_rendersPermissionDeniedCopyAndInvokesCallback',
      (WidgetTester tester) async {
        final FakeMobileScannerPlatform fakeScannerPlatform =
            FakeMobileScannerPlatform(
              startException: const MobileScannerException(
                errorCode: MobileScannerErrorCode.permissionDenied,
              ),
            );
        addTearDown(fakeScannerPlatform.closeStreams);
        MobileScannerPlatform.instance = fakeScannerPlatform;

        int permissionDeniedCallCount = 0;
        int scannerUnavailableCallCount = 0;

        await tester.pumpWidget(
          buildHarness(
            onPermissionDenied: () {
              permissionDeniedCallCount++;
            },
            onScannerUnavailable: () {
              scannerUnavailableCallCount++;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Camera access denied'), findsOneWidget);
        expect(
          find.text(
            'Allow camera permission in system settings or import a .conf file instead.',
          ),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.no_photography_outlined), findsOneWidget);
        expect(find.text('Camera unavailable'), findsNothing);
        expect(permissionDeniedCallCount, 1);
        expect(scannerUnavailableCallCount, 0);
        expect(
          find.byType(BackdropFilter).evaluate().length,
          lessThanOrEqualTo(2),
        );
      },
    );

    // Context: MobileScanner fails with MobileScannerErrorCode.unsupported, controllerUninitialized, or genericError on camera-less hardware.
    // Expected result: Renders camera-unavailable warning banner copy and invokes onScannerUnavailable once without falsely reporting permission denial.
    testWidgets(
      'build_unsupportedOrControllerError_rendersCameraUnavailableCopyAndInvokesCallback',
      (WidgetTester tester) async {
        for (final MobileScannerErrorCode unavailableCode
            in const <MobileScannerErrorCode>[
              MobileScannerErrorCode.unsupported,
              MobileScannerErrorCode.controllerUninitialized,
              MobileScannerErrorCode.genericError,
            ]) {
          MobileScannerController.resetPlatformSessionOwner();
          final FakeMobileScannerPlatform fakeScannerPlatform =
              FakeMobileScannerPlatform(
                startException: MobileScannerException(
                  errorCode: unavailableCode,
                ),
              );
          addTearDown(fakeScannerPlatform.closeStreams);
          MobileScannerPlatform.instance = fakeScannerPlatform;

          int permissionDeniedCallCount = 0;
          int scannerUnavailableCallCount = 0;

          await tester.pumpWidget(
            KeyedSubtree(
              key: ValueKey<String>('scanner_${unavailableCode.name}'),
              child: buildHarness(
                onPermissionDenied: () {
                  permissionDeniedCallCount++;
                },
                onScannerUnavailable: () {
                  scannerUnavailableCallCount++;
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Camera unavailable'), findsOneWidget);
          expect(
            find.text(
              'No compatible camera was detected on this device. Import or paste a .conf configuration instead.',
            ),
            findsOneWidget,
          );
          expect(find.byIcon(Icons.videocam_off_outlined), findsOneWidget);
          expect(find.text('Camera access denied'), findsNothing);
          expect(scannerUnavailableCallCount, 1);
          expect(permissionDeniedCallCount, 0);
        }
      },
    );

    // Context: WireguardQrScannerDialogWidget.show is opened modally and receives a non-empty QR BarcodeCapture.
    // Expected result: Closes the modal dialog and resolves the returned Future with the decoded .conf text payload.
    testWidgets('show_qrBarcodeDetected_popsModalWithDecodedPayload', (
      WidgetTester tester,
    ) async {
      final FakeMobileScannerPlatform fakeScannerPlatform =
          FakeMobileScannerPlatform();
      addTearDown(fakeScannerPlatform.closeStreams);
      MobileScannerPlatform.instance = fakeScannerPlatform;

      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          locale: const Locale('en'),
          supportedLocales: OpenfinMobileLocalizations.supportedLocales,
          localizationsDelegates:
              OpenfinMobileLocalizations.localizationsDelegates,
          home: Builder(
            builder: (BuildContext context) {
              hostContext = context;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );

      final Future<String?> dialogFuture = WireguardQrScannerDialogWidget.show(
        context: hostContext,
      );
      await tester.pumpAndSettle();

      const String expectedPayload = '[Interface]\nAddress = 10.8.0.2/32\n';
      fakeScannerPlatform.emitQrCode(expectedPayload);
      await tester.pumpAndSettle();

      expect(await dialogFuture, expectedPayload);
    });
  });
}
