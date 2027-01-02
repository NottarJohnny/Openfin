import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/integrations/settings_integrations_detail_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_companion_onboarding_server_service.dart';
import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_seerr_connection_service.dart';
import '../../../support/fake_wireguard_profile_import_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('SettingsIntegrationsOnboardingTest', () {
    Widget createHarness({
      required ProviderContainer container,
      required OpenfinFormFactor formFactor,
      Size viewportSize = const Size(1280, 720),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return UncontrolledProviderScope(
        container: container,
        child: OpenfinLayoutScope(
          formFactor: formFactor,
          child: MediaQuery(
            data: MediaQueryData(size: viewportSize),
            child: MaterialApp(
              theme: darkTheme,
              locale: const Locale('en'),
              supportedLocales: FeatureSettingsLocalizations.supportedLocales,
              localizationsDelegates:
                  FeatureSettingsLocalizations.localizationsDelegates,
              home: const Scaffold(
                body: GlassAmbientBackdropWidget(
                  child: SettingsIntegrationsDetailView(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    ProviderContainer createContainer({
      required OpenfinAppPlatform platform,
      required WireguardProfileImportService importService,
      FakeCompanionOnboardingServerService? companionServerService,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final FakeWireguardTunnelService tunnelService =
          FakeWireguardTunnelService();
      final FakeCompanionOnboardingServerService serverService =
          companionServerService ?? FakeCompanionOnboardingServerService();
      addTearDown(() async {
        await tunnelService.dispose();
        if (companionServerService == null) {
          await serverService.dispose();
        }
      });

      return ProviderContainer(
        overrides: [
          openfinAppPlatformProvider.overrideWithValue(platform),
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
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          wireguardProfileImportServiceProvider.overrideWithValue(
            importService,
          ),
          companionOnboardingServerServiceProvider.overrideWithValue(
            serverService,
          ),
        ],
      );
    }

    // Context: SettingsIntegrationsDetailView renders on OpenfinAppPlatform.tv with default TV flags and UnsupportedWireguardProfileImportService.
    // Expected result: Shows the Phone Companion banner card, shows the Phone Companion WireGuard setup tile (while hiding file picker & camera QR scan), and highlights Jellyfin Quick Connect as the primary autofocused CTA.
    testWidgets(
      'build_tvPlatformDefaults_showsPhoneCompanionBannerWireguardTileAndPrimaryQuickConnect',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ProviderContainer container = createContainer(
          platform: OpenfinAppPlatform.tv,
          importService: const UnsupportedWireguardProfileImportService(),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createHarness(container: container, formFactor: OpenfinFormFactor.tv),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('companion_onboarding_banner_card'),
          ),
          findsOneWidget,
        );

        // Switch Network & VPN to VPN mode so the WireGuard setup methods grid renders.
        final Finder vpnSegment = find.byKey(
          const ValueKey<String>('network_transport_option_vpn'),
        );
        await tester.ensureVisible(vpnSegment);
        await tester.tap(vpnSegment);
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('wireguard_setup_phone_companion_tile'),
          ),
          findsOneWidget,
        );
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

        // Switch to Jellyfin tab: Quick Connect must be primary & autofocused, while Connect is secondary.
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder quickConnectButtonFinder = find.byKey(
          const ValueKey<String>('jellyfin_quick_connect_button'),
        );
        expect(quickConnectButtonFinder, findsOneWidget);
        final GlassActionButtonWidget quickConnectButton = tester
            .widget<GlassActionButtonWidget>(quickConnectButtonFinder);
        expect(quickConnectButton.variant, GlassButtonVariant.primary);
        expect(quickConnectButton.autofocus, isTrue);

        final GlassActionButtonWidget submitButton = tester
            .widget<GlassActionButtonWidget>(
              find.byKey(const ValueKey<String>('jellyfin_submit_button')),
            );
        expect(submitButton.variant, GlassButtonVariant.secondary);
      },
    );

    // Context: SettingsIntegrationsDetailView renders on OpenfinAppPlatform.mobile with default mobile flags.
    // Expected result: Hides the Phone Companion banner and WireGuard companion tile by default, and renders Jellyfin Quick Connect as a secondary button alongside the primary password sign-in button.
    testWidgets(
      'build_mobilePlatformDefaults_hidesPhoneCompanionAndShowsSecondaryQuickConnect',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ProviderContainer container = createContainer(
          platform: OpenfinAppPlatform.mobile,
          importService: FakeWireguardProfileImportService(),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createHarness(
            container: container,
            formFactor: OpenfinFormFactor.touch,
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('companion_onboarding_banner_card'),
          ),
          findsNothing,
        );

        final Finder vpnSegment = find.byKey(
          const ValueKey<String>('network_transport_option_vpn'),
        );
        await tester.ensureVisible(vpnSegment);
        await tester.tap(vpnSegment);
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('wireguard_setup_phone_companion_tile'),
          ),
          findsNothing,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final GlassActionButtonWidget quickConnectButton = tester
            .widget<GlassActionButtonWidget>(
              find.byKey(
                const ValueKey<String>('jellyfin_quick_connect_button'),
              ),
            );
        expect(quickConnectButton.variant, GlassButtonVariant.secondary);

        final GlassActionButtonWidget submitButton = tester
            .widget<GlassActionButtonWidget>(
              find.byKey(const ValueKey<String>('jellyfin_submit_button')),
            );
        expect(submitButton.variant, GlassButtonVariant.primary);
      },
    );

    // Context: While SettingsIntegrationsDetailView is mounted on TV, capability.onboarding.phone_companion and capability.jellyfin.quick_connect are toggled OFF and back ON live.
    // Expected result: Both Phone Companion banner/tile and Jellyfin Quick Connect CTA hide and reappear cleanly in real time with zero exceptions.
    testWidgets(
      'hotToggle_phoneCompanionAndQuickConnectFlags_updatesUiLiveWithoutErrors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final ProviderContainer container = createContainer(
          platform: OpenfinAppPlatform.tv,
          importService: const UnsupportedWireguardProfileImportService(),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createHarness(container: container, formFactor: OpenfinFormFactor.tv),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('companion_onboarding_banner_card'),
          ),
          findsOneWidget,
        );

        // Toggle Phone Companion OFF live.
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
              isEnabled: false,
            );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>('companion_onboarding_banner_card'),
          ),
          findsNothing,
        );

        // Toggle Phone Companion back ON live.
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
              isEnabled: true,
            );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(
            const ValueKey<String>('companion_onboarding_banner_card'),
          ),
          findsOneWidget,
        );

        // Switch to Jellyfin tab and toggle Quick Connect OFF -> ON live.
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_button')),
          findsOneWidget,
        );

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityJellyfinQuickConnect,
              isEnabled: false,
            );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_button')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('jellyfin_submit_button')),
          findsOneWidget,
        );

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityJellyfinQuickConnect,
              isEnabled: true,
            );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_button')),
          findsOneWidget,
        );
      },
    );
  });
}
