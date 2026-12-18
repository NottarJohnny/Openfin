import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/integrations/settings_integrations_detail_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_seerr_connection_service.dart';
import '../../../support/fake_wireguard_profile_import_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('SettingsIntegrationsDetailViewTest', () {
    Widget createHarness({
      required ProviderContainer container,
      Size viewportSize = const Size(1200, 800),
      String? initialIntegrationTab,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: MediaQueryData(size: viewportSize),
          child: MaterialApp(
            theme: darkTheme,
            locale: const Locale('en'),
            supportedLocales: FeatureSettingsLocalizations.supportedLocales,
            localizationsDelegates:
                FeatureSettingsLocalizations.localizationsDelegates,
            home: Scaffold(
              body: GlassAmbientBackdropWidget(
                child: SettingsIntegrationsDetailView(
                  initialIntegrationTab: initialIntegrationTab,
                ),
              ),
            ),
          ),
        ),
      );
    }

    ProviderContainer createContainer({
      FakeWireguardTunnelService? tunnelService,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(localStore),
          secureKeyValueStoreProvider.overrideWithValue(secureStore),
          featureFlagDefinitionsProvider.overrideWithValue(
            SettingsModuleManifest.buildDescriptor().featureFlags,
          ),
          serverCredentialsVaultServiceProvider.overrideWithValue(
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: secureStore,
            ),
          ),
          jellyfinConnectionServiceProvider.overrideWithValue(
            FakeJellyfinConnectionService(),
          ),
          seerrConnectionServiceProvider.overrideWithValue(
            FakeSeerrConnectionService(),
          ),
          wireguardTunnelServiceProvider.overrideWithValue(
            tunnelService ?? FakeWireguardTunnelService(),
          ),
          wireguardProfileImportServiceProvider.overrideWithValue(
            FakeWireguardProfileImportService(),
          ),
        ],
      );
    }

    // Context: Default feature flags are enabled for Network & VPN, Jellyfin, and Seerr.
    // Expected result: Renders Network & VPN as Tab #1 (priority 5) ahead of Jellyfin (10) and Seerr (20) and selects Network & VPN initially.
    testWidgets(
      'build_defaultFlags_rendersNetworkVpnAsFirstTabAheadOfJellyfinAndSeerr',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final ProviderContainer container = createContainer(
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        final Finder networkTab = find.byKey(
          const ValueKey<String>(
            'settings_integrations_tab_${SettingsModuleManifest.networkTransportIntegrationSectionId}',
          ),
        );
        final Finder jellyfinTab = find.byKey(
          const ValueKey<String>(
            'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
          ),
        );
        final Finder seerrTab = find.byKey(
          const ValueKey<String>(
            'settings_integrations_tab_${SettingsModuleManifest.seerrIntegrationSectionId}',
          ),
        );

        expect(networkTab, findsOneWidget);
        expect(jellyfinTab, findsOneWidget);
        expect(seerrTab, findsOneWidget);
        expect(
          tester.getTopLeft(networkTab).dx,
          lessThan(tester.getTopLeft(jellyfinTab).dx),
        );
        expect(
          tester.getTopLeft(jellyfinTab).dx,
          lessThan(tester.getTopLeft(seerrTab).dx),
        );
        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );
      },
    );

    // Context: SettingsIntegrationsDetailView receives initialIntegrationTab: 'network' across compact (390x844) and split (1280x800) viewports.
    // Expected result: Selects and renders the Network & VPN section card cleanly on both compact and split viewport widths.
    testWidgets(
      'build_initialIntegrationTabNetwork_selectsNetworkVpnTabAcrossCompactAndSplit',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final Size viewport in const <Size>[
          Size(390, 844),
          Size(1280, 800),
        ]) {
          tester.view.physicalSize = viewport;
          final FakeWireguardTunnelService tunnelService =
              FakeWireguardTunnelService();
          final ProviderContainer container = createContainer(
            tunnelService: tunnelService,
          );

          await tester.pumpWidget(
            createHarness(
              container: container,
              viewportSize: viewport,
              initialIntegrationTab: 'network',
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(
              const ValueKey<String>(
                'network_transport_integration_section_card',
              ),
            ),
            findsOneWidget,
          );

          container.dispose();
          await tunnelService.dispose();
        }
      },
    );

    // Context: User opens the Jellyfin and Seerr integration tabs and taps the Active Transport Status Banner CTA ("Manage Network & VPN").
    // Expected result: Tapping the banner action on either Jellyfin or Seerr switches directly back to Tab #1 (Network & VPN).
    testWidgets(
      'build_activeTransportBannerOnJellyfinAndSeerr_switchesToNetworkVpnTabOnTap',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final ProviderContainer container = createContainer(
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Manage Network & VPN'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.seerrIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsOneWidget,
        );

        await tester.tap(find.text('Manage Network & VPN'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsOneWidget,
        );
      },
    );

    // Context: Network & VPN tab is currently active when section.settings.network_transport.enabled is toggled OFF live, and later all integration flags are disabled.
    // Expected result: Immediately falls back to Jellyfin without crashing, and renders GlassEmptyStateWidget when all integration flags are OFF.
    testWidgets(
      'build_toggleNetworkTransportSectionFlagOffLive_fallsBackToJellyfinWithoutCrash',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final FakeWireguardTunnelService tunnelService =
            FakeWireguardTunnelService();
        addTearDown(tunnelService.dispose);
        final ProviderContainer container = createContainer(
          tunnelService: tunnelService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>(
              'network_transport_integration_section_card',
            ),
          ),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsOneWidget,
        );
        expect(find.text('Manage Network & VPN'), findsNothing);

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.settingsIntegrationJellyfin,
              isEnabled: false,
            );
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.settingsIntegrationSeerr,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('No Integrations Installed Yet'), findsOneWidget);
      },
    );
  });
}
