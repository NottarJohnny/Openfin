import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PlayerCastDevicePickerSheetWidgetTest', () {
    Widget wrapWithTheme(Widget child, {bool reducedTransparency = false}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: SizedBox(width: 840, height: 600, child: child)),
      );
    }

    PlayerCastDevicePickerSheetWidget buildSheet({
      List<PlayerCastDeviceItemData> devices =
          const <PlayerCastDeviceItemData>[],
      bool isScanning = false,
      double volume = 0.7,
      String? connectedDeviceName,
      String? vpnRelayBadgeLabel,
      String? infoBannerMessage,
      ValueChanged<String>? onSelectDevice,
      VoidCallback? onRescan,
      ValueChanged<double>? onVolumeChanged,
      VoidCallback? onDisconnect,
      VoidCallback? onClose,
    }) {
      return PlayerCastDevicePickerSheetWidget(
        title: 'Cast to device',
        closeTooltip: 'Close',
        scanningLabel: 'Searching for devices...',
        emptyTitle: 'No cast devices found',
        emptyMessage: 'Make sure your device is on the same Wi-Fi network.',
        rescanButtonLabel: 'Rescan',
        connectedBadgeLabel: 'Connected',
        connectingBadgeLabel: 'Connecting...',
        volumeLabel: 'Cast volume',
        disconnectButtonLabel: 'Stop casting',
        devices: devices,
        isScanning: isScanning,
        volume: volume,
        connectedDeviceName: connectedDeviceName,
        vpnRelayBadgeLabel: vpnRelayBadgeLabel,
        infoBannerMessage: infoBannerMessage,
        onSelectDevice: onSelectDevice ?? (_) {},
        onRescan: onRescan ?? () {},
        onVolumeChanged: onVolumeChanged ?? (_) {},
        onDisconnect: onDisconnect ?? () {},
        onClose: onClose ?? () {},
      );
    }

    // Context: Device picker sheet is rendered with two discovered receivers (Chromecast and AirPlay).
    // Expected result: Renders both device tiles with their names/models and invokes onSelectDevice with the tapped device ID.
    testWidgets('build_withDevices_rendersTilesAndInvokesSelectionCallback', (
      WidgetTester tester,
    ) async {
      String? selectedDeviceId;
      await tester.pumpWidget(
        wrapWithTheme(
          buildSheet(
            devices: const <PlayerCastDeviceItemData>[
              PlayerCastDeviceItemData(
                id: 'cast-1',
                name: 'Living Room TV',
                protocol: PlayerCastDeviceProtocol.googleCast,
                subtitle: 'Chromecast Ultra',
              ),
              PlayerCastDeviceItemData(
                id: 'airplay-1',
                name: 'Bedroom Apple TV',
                protocol: PlayerCastDeviceProtocol.airPlay,
                subtitle: 'Apple TV 4K',
              ),
            ],
            onSelectDevice: (String deviceId) => selectedDeviceId = deviceId,
          ),
        ),
      );

      expect(find.text('Living Room TV'), findsOneWidget);
      expect(find.text('Bedroom Apple TV'), findsOneWidget);

      await tester.tap(find.text('Living Room TV'));
      await tester.pump();
      expect(selectedDeviceId, 'cast-1');
    });

    // Context: Device picker sheet has zero discovered devices and no connected device.
    // Expected result: Renders the empty-state title, guidance copy, and invokes onRescan when Rescan is tapped.
    testWidgets('build_emptyState_rendersGuidanceAndRescanCallback', (
      WidgetTester tester,
    ) async {
      int rescanCount = 0;
      await tester.pumpWidget(
        wrapWithTheme(buildSheet(onRescan: () => rescanCount += 1)),
      );

      expect(find.text('No cast devices found'), findsOneWidget);
      expect(
        find.text('Make sure your device is on the same Wi-Fi network.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Rescan'));
      await tester.pump();
      expect(rescanCount, 1);
    });

    // Context: Device picker sheet is opened while connected to "Living Room TV".
    // Expected result: Renders the remote volume Slider and Stop casting button, invoking onVolumeChanged and onDisconnect cleanly.
    testWidgets('build_whenConnected_rendersVolumeSliderAndDisconnectButton', (
      WidgetTester tester,
    ) async {
      double? updatedVolume;
      int disconnectCount = 0;

      await tester.pumpWidget(
        wrapWithTheme(
          buildSheet(
            connectedDeviceName: 'Living Room TV',
            volume: 0.5,
            onVolumeChanged: (double volume) => updatedVolume = volume,
            onDisconnect: () => disconnectCount += 1,
          ),
        ),
      );

      expect(find.text('Cast volume'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
      expect(find.text('Stop casting'), findsOneWidget);

      final Slider volumeSlider = tester.widget<Slider>(find.byType(Slider));
      volumeSlider.onChanged?.call(0.8);
      expect(updatedVolume, closeTo(0.8, 0.001));

      await tester.tap(find.text('Stop casting'));
      await tester.pump();
      expect(disconnectCount, 1);
    });

    // Context: Device picker sheet is rendered with Reduced Transparency accessibility mode enabled.
    // Expected result: Mounts zero BackdropFilter blur layers while keeping sheet content visible.
    testWidgets('build_reducedTransparencyMode_disablesBackdropFilter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(buildSheet(), reducedTransparency: true),
      );

      expect(find.text('Cast to device'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });

    // Context: Device picker sheet is rendered in standard translucent Glass mode with devices and close button.
    // Expected result: Mounts at most 1 BackdropFilter layer (outer elevated sheet only, zero nested blur on inner buttons).
    testWidgets('build_standardGlassMode_mountsAtMostOneBackdropFilter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          buildSheet(
            devices: const <PlayerCastDeviceItemData>[
              PlayerCastDeviceItemData(
                id: 'cast-1',
                name: 'Living Room TV',
                protocol: PlayerCastDeviceProtocol.googleCast,
              ),
            ],
          ),
        ),
      );

      final int blurLayerCount = tester
          .widgetList<BackdropFilter>(find.byType(BackdropFilter))
          .length;
      expect(blurLayerCount, lessThanOrEqualTo(1));
    });

    // Context: Device picker sheet renders in VPN mode with both vpnRelayBadgeLabel and infoBannerMessage populated.
    // Expected result: Renders the VPN status badge and compact notice strip while keeping total BackdropFilter layers <= 1.
    testWidgets('build_withVpnBadgeAndInfoBanner_rendersBothWithinBlurBudget', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          buildSheet(
            vpnRelayBadgeLabel: 'Relaying via VPN',
            infoBannerMessage:
                'Keep Openfin open in the foreground while casting over VPN.',
            devices: const <PlayerCastDeviceItemData>[
              PlayerCastDeviceItemData(
                id: 'cast-1',
                name: 'Living Room TV',
                protocol: PlayerCastDeviceProtocol.googleCast,
              ),
            ],
          ),
        ),
      );

      expect(find.text('Relaying via VPN'), findsOneWidget);
      expect(
        find.text(
          'Keep Openfin open in the foreground while casting over VPN.',
        ),
        findsOneWidget,
      );
      expect(find.byType(GlassStatusBadgeWidget), findsOneWidget);
      expect(find.byType(GlassCompactNoticeStripWidget), findsOneWidget);
      final int blurLayerCount = tester
          .widgetList<BackdropFilter>(find.byType(BackdropFilter))
          .length;
      expect(blurLayerCount, lessThanOrEqualTo(1));
    });
  });
}
