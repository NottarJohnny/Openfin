import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/integrations/network/wireguard_setup_methods_grid_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('WireguardSetupMethodsGridWidgetTest', () {
    Widget buildHarness({
      required Set<WireguardImportMethod> supportedImportMethods,
      required bool canScanQrCode,
      required bool isTvPlatform,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        locale: const Locale('en'),
        supportedLocales: FeatureSettingsLocalizations.supportedLocales,
        localizationsDelegates:
            FeatureSettingsLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: WireguardSetupMethodsGridWidget(
              supportedImportMethods: supportedImportMethods,
              canScanQrCode: canScanQrCode,
              isTvPlatform: isTvPlatform,
              isActionInFlight: false,
              onImportFilePressed: () {},
              onPasteConfigPressed: () {},
              onScanQrPressed: () {},
              onManualEntryPressed: () {},
            ),
          ),
        ),
      );
    }

    // Context: WireguardSetupMethodsGridWidget renders on Android TV with UnsupportedWireguardProfileImportService supportedImportMethods ({pasteConfig, manualEntry}).
    // Expected result: Completely hides File Import and Camera QR Scan tiles, displays Paste Config and Manual Entry tiles, and shows TV manual-only guidance copy.
    testWidgets(
      'build_tvSupportedMethods_hidesFileImportAndQrScanShowsPasteAndManualOnly',
      (WidgetTester tester) async {
        const UnsupportedWireguardProfileImportService tvImportService =
            UnsupportedWireguardProfileImportService();

        await tester.pumpWidget(
          buildHarness(
            supportedImportMethods: tvImportService.supportedImportMethods,
            canScanQrCode: tvImportService.canScanQrCode,
            isTvPlatform: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('wireguard_setup_import_file_tile'),
          ),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('wireguard_setup_scan_qr_tile')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('wireguard_setup_paste_config_tile'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('wireguard_setup_manual_entry_tile'),
          ),
          findsOneWidget,
        );
        expect(
          find.text(
            'Paste a WireGuard .conf configuration or enter your tunnel settings manually.',
          ),
          findsOneWidget,
        );
      },
    );

    // Context: WireguardSetupMethodsGridWidget renders on mobile with all 4 WireguardImportMethod values supported and canScanQrCode: true.
    // Expected result: Renders all 4 onboarding method tiles (File Import, Paste Config, Scan QR Code, Manual Entry) cleanly.
    testWidgets('build_mobileSupportedMethods_showsAllFourMethods', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildHarness(
          supportedImportMethods: const <WireguardImportMethod>{
            WireguardImportMethod.configFile,
            WireguardImportMethod.pasteConfig,
            WireguardImportMethod.qrCode,
            WireguardImportMethod.manualEntry,
          },
          canScanQrCode: true,
          isTvPlatform: false,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('wireguard_setup_import_file_tile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('wireguard_setup_paste_config_tile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('wireguard_setup_scan_qr_tile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('wireguard_setup_manual_entry_tile')),
        findsOneWidget,
      );
    });
  });
}
