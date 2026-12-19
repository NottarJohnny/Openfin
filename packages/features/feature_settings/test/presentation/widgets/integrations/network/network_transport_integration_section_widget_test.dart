import 'dart:convert';
import 'dart:typed_data';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../support/fake_wireguard_profile_import_service.dart';
import '../../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('NetworkTransportIntegrationSectionWidgetTest', () {
    final String validPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String validPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 225 - index)),
    );
    final String validPresharedKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 80)),
    );

    WireguardTunnelProfile buildStoredProfile() {
      return WireguardTunnelProfile(
        profileName: 'Home NAS VPN',
        interfaceConfig: WireguardInterfaceConfig(
          privateKey: validPrivateKey,
          addresses: const <String>['10.8.0.2/32'],
          dnsServers: const <String>['10.8.0.1'],
        ),
        peerConfig: WireguardPeerConfig(
          publicKey: validPeerPublicKey,
          presharedKey: validPresharedKey,
          endpoint: 'vpn.example.com:51820',
          allowedIps: const <String>['10.8.0.0/24'],
          persistentKeepaliveSeconds: 25,
        ),
      );
    }

    Widget buildHarness({
      required ProviderContainer container,
      Locale locale = const Locale('en'),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: darkTheme,
          locale: locale,
          supportedLocales: FeatureSettingsLocalizations.supportedLocales,
          localizationsDelegates:
              FeatureSettingsLocalizations.localizationsDelegates,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: NetworkTransportIntegrationSectionWidget(),
            ),
          ),
        ),
      );
    }

    ProviderContainer createContainer({
      required InMemoryKeyValueStore localStore,
      required InMemorySecureKeyValueStore secureStore,
      required FakeWireguardTunnelService tunnelService,
      WireguardProfileVaultService? vaultService,
      FakeWireguardProfileImportService? importService,
    }) {
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(localStore),
          secureKeyValueStoreProvider.overrideWithValue(secureStore),
          featureFlagDefinitionsProvider.overrideWithValue(
            SettingsModuleManifest.buildDescriptor().featureFlags,
          ),
          networkTransportPreferencesServiceProvider.overrideWithValue(
            PersistentNetworkTransportPreferencesService(
              keyValueStore: localStore,
              secureKeyValueStore: secureStore,
            ),
          ),
          wireguardProfileVaultServiceProvider.overrideWithValue(
            vaultService ??
                EncryptedWireguardProfileVaultService(
                  secureKeyValueStore: secureStore,
                ),
          ),
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          wireguardProfileImportServiceProvider.overrideWithValue(
            importService ?? FakeWireguardProfileImportService(),
          ),
        ],
      );
    }

    // Context: VPN mode is selected without a stored profile on a camera-less host (canScanQrCode: false).
    // Expected result: Renders the 4 setup tiles with the Scan QR tile disabled and displaying camera-unavailable fallback guidance.
    testWidgets(
      'build_vpnUnconfigured_hidesOrDisablesQrScanWhenCameraUnavailable',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.networkTransportMode:
                NetworkTransportMode.vpn.storageValue,
          },
        );
        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final FakeWireguardProfileImportService importService =
            FakeWireguardProfileImportService();

        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: InMemorySecureKeyValueStore(),
          tunnelService: tunnelService,
          importService: importService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container: container));
        await tester.pumpAndSettle();

        final GlassActionTileWidget qrTile = tester
            .widget<GlassActionTileWidget>(
              find.byKey(
                const ValueKey<String>('wireguard_setup_scan_qr_tile'),
              ),
            );
        expect(qrTile.onTap, isNull);
        expect(qrTile.subtitle, contains('unavailable on this device'));

        await tester.tap(
          find.byKey(const ValueKey<String>('wireguard_setup_scan_qr_tile')),
        );
        await tester.pumpAndSettle();
        expect(importService.scanQrCallCount, 0);
      },
    );

    // Context: User taps Edit Profile on an existing encrypted WireGuard profile, updates Peer Endpoint, and leaves secret fields blank.
    // Expected result: Shows masked vault-secret placeholders without exposing raw keys and preserves stored PrivateKey and PresharedKey on save.
    testWidgets(
      'build_editExistingProfile_showsMaskedKeyPlaceholdersAndPreservesVaultKeys',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.networkTransportMode:
                NetworkTransportMode.vpn.storageValue,
          },
        );
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        final EncryptedWireguardProfileVaultService vaultService =
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            );
        await vaultService.saveProfile(
          SaveWireguardProfileRequest(profile: buildStoredProfile()),
        );

        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
          vaultService: vaultService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container: container));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('wireguard_edit_profile_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text(validPrivateKey), findsNothing);
        expect(find.text(validPresharedKey), findsNothing);
        expect(
          find.text('Saved in secure vault — leave blank to keep'),
          findsNWidgets(2),
        );

        final Finder endpointField = find.descendant(
          of: find.byKey(const ValueKey<String>('wireguard_endpoint_field')),
          matching: find.byType(TextField),
        );
        await tester.enterText(endpointField, 'vpn-rotated.example.com:51820');
        await tester.pumpAndSettle();

        final Finder saveButton = find.byKey(
          const ValueKey<String>('wireguard_form_save_button'),
        );
        await tester.ensureVisible(saveButton);
        await tester.tap(saveButton);
        await tester.pumpAndSettle();

        final WireguardTunnelProfile savedProfile =
            (await vaultService.getProfile(
              const GetWireguardProfileRequest(),
            )).data!;
        expect(
          savedProfile.peerConfig.endpoint,
          'vpn-rotated.example.com:51820',
        );
        expect(savedProfile.interfaceConfig.privateKey, validPrivateKey);
        expect(savedProfile.peerConfig.presharedKey, validPresharedKey);
      },
    );

    // Context: WireGuard tunnel transitions from a verified Connected state to a Handshake Failed timeout state.
    // Expected result: Connected state renders Profile Name, Endpoint, Tunnel IP, and formatted KiB traffic; Handshake Failed renders timeout banner and recovery CTAs.
    testWidgets(
      'build_connectedAndHandshakeFailedStates_rendersTelemetryAndRecoveryActions',
      (WidgetTester tester) async {
        final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
          initialEntries: <String, String>{
            OpenfinStorageKeys.networkTransportMode:
                NetworkTransportMode.vpn.storageValue,
          },
        );
        final InMemorySecureKeyValueStore secureStore =
            InMemorySecureKeyValueStore();
        await EncryptedWireguardProfileVaultService(
          secureKeyValueStore: secureStore,
        ).saveProfile(
          SaveWireguardProfileRequest(profile: buildStoredProfile()),
        );

        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final ProviderContainer container = createContainer(
          localStore: localStore,
          secureStore: secureStore,
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(buildHarness(container: container));
        await tester.pumpAndSettle();

        expect(find.text('VPN • Connected'), findsOneWidget);
        expect(find.text('Home NAS VPN'), findsOneWidget);
        expect(find.text('vpn.example.com:51820'), findsOneWidget);
        expect(find.text('10.8.0.2/32'), findsOneWidget);
        expect(find.textContaining('64.0 KiB'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('wireguard_disconnect_button')),
          findsOneWidget,
        );

        tunnelService.shouldFailHandshake = true;
        await container
            .read(networkTransportProvider.notifier)
            .connectOrReconnect(isReconnect: true);
        await tester.pumpAndSettle();

        expect(find.text('VPN • Handshake Failed'), findsOneWidget);
        expect(find.text('WireGuard handshake failed'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('wireguard_switch_to_web_button')),
          findsOneWidget,
        );
      },
    );

    // Context: NetworkTransportIntegrationSectionWidget is mounted under the French locale (Locale('fr')) in unconfigured VPN mode.
    // Expected result: Renders complete French copy for header, transport options, and setup method tiles with zero exceptions.
    testWidgets('build_frenchLocale_rendersCompleteLocalizedCopy', (
      WidgetTester tester,
    ) async {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
        initialEntries: <String, String>{
          OpenfinStorageKeys.networkTransportMode:
              NetworkTransportMode.vpn.storageValue,
        },
      );
      final FakeWireguardTunnelService tunnelService =
          FakeWireguardTunnelService();
      addTearDown(tunnelService.dispose);
      final ProviderContainer container = createContainer(
        localStore: localStore,
        secureStore: InMemorySecureKeyValueStore(),
        tunnelService: tunnelService,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildHarness(container: container, locale: const Locale('fr')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Réseau & VPN'), findsOneWidget);
      expect(find.text('Web (HTTPS direct)'), findsOneWidget);
      expect(find.text('VPN (WireGuard)'), findsOneWidget);
      expect(find.text('Importer un fichier .conf'), findsOneWidget);
      expect(find.text('Coller une configuration .conf'), findsOneWidget);
      expect(find.text('Saisir manuellement'), findsOneWidget);
    });
  });
}
