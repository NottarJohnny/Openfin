import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/integrations/settings_integrations_detail_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_seerr_connection_service.dart';

void main() {
  group('SettingsIntegrationsDetailViewTest', () {
    Widget createHarness({
      required ProviderContainer container,
      Size viewportSize = const Size(1200, 800),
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
            home: const Scaffold(
              body: GlassAmbientBackdropWidget(
                child: SettingsIntegrationsDetailView(),
              ),
            ),
          ),
        ),
      );
    }

    ProviderContainer createContainer() {
      return ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(InMemoryKeyValueStore()),
          serverCredentialsVaultServiceProvider.overrideWithValue(
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            ),
          ),
          jellyfinConnectionServiceProvider.overrideWithValue(
            FakeJellyfinConnectionService(),
          ),
          seerrConnectionServiceProvider.overrideWithValue(
            FakeSeerrConnectionService(),
          ),
        ],
      );
    }

    // Context: Default Network & VPN, Jellyfin, and Seerr integration feature flags are enabled.
    // Expected result: Renders the pill tab bar with Network & VPN first (priority 5), then Jellyfin (10) and Seerr (20), and switches cleanly across tabs.
    testWidgets(
      'build_bothIntegrationsEnabled_rendersJellyfinAndSeerrTabsAndSwitchesCleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer container = createContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_integrations_tab_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.networkTransportIntegrationSectionId}',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.seerrIntegrationSectionId}',
            ),
          ),
          findsOneWidget,
        );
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
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsNothing,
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
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsNothing,
        );
      },
    );

    // Context: Seerr tab is selected while Network & VPN is disabled and settings.integration.seerr is disabled live via featureFlagsProvider.
    // Expected result: Falls back cleanly to the Jellyfin card with zero error and hides the redundant single-item tab bar.
    testWidgets(
      'disableActiveIntegrationFlag_seerrSelected_fallsBackToJellyfinWithoutTabBar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer container = createContainer();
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

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.settingsIntegrationSeerr,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey<String>('settings_integrations_tab_bar')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsNothing,
        );
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsOneWidget,
        );
      },
    );

    // Context: All built-in integration flags (Network & VPN, Jellyfin, and Seerr) are disabled live with no external settings.integrations slot entries.
    // Expected result: Renders the localized integrations empty state without a tab bar.
    testWidgets(
      'disableAllIntegrationFlags_noExternalEntries_rendersEmptyStateWithoutTabBar',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer container = createContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
              isEnabled: false,
            );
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
        expect(
          find.byKey(const ValueKey<String>('settings_integrations_tab_bar')),
          findsNothing,
        );
        expect(find.text('No Integrations Installed Yet'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey<String>('seerr_integration_section_card')),
          findsNothing,
        );
      },
    );
  });
}
