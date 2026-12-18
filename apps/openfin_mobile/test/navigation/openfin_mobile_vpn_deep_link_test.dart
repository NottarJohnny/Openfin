import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_mobile/src/app/openfin_mobile_bootstrap.dart';

import '../support/fake_mobile_jellyfin_connection_service.dart';
import '../support/fake_mobile_seerr_connection_service.dart';

void main() {
  group('OpenfinMobileVpnDeepLinkTest', () {
    // Context: Openfin Mobile cold-starts in persisted VPN mode with no WireGuard profile across compact and split viewports, and the user taps the recovery CTA.
    // Expected result: Navigates directly to /settings/integrations?tab=network and opens Tab #1 (Network & VPN).
    testWidgets(
      'recoveryCta_vpnModeUnconfigured_navigatesToSettingsIntegrationsNetworkTab',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final Size viewport in const <Size>[
          Size(390, 844),
          Size(1280, 800),
        ]) {
          tester.view.physicalSize = viewport;
          final InMemoryKeyValueStore localStore = InMemoryKeyValueStore(
            initialEntries: <String, String>{
              OpenfinStorageKeys.languagePreference: 'en',
              OpenfinStorageKeys.networkTransportMode:
                  NetworkTransportMode.vpn.storageValue,
            },
          );

          final ProviderScope
          rootScope = await OpenfinMobileBootstrap.createRootScope(
            localKeyValueStore: localStore,
            secureKeyValueStore: InMemorySecureKeyValueStore(),
            wireguardTunnelService: const UnsupportedWireguardTunnelService(),
            wireguardProfileImportService:
                const UnsupportedWireguardProfileImportService(),
            jellyfinConnectionService: FakeMobileJellyfinConnectionService(),
            seerrConnectionService: FakeMobileSeerrConnectionService(),
            initializeMediaKit: false,
            scopeKey: ValueKey<String>(
              'vpn_deep_link_${viewport.width.toInt()}',
            ),
          );

          await tester.pumpWidget(rootScope);
          await tester.pumpAndSettle();

          expect(find.text('WireGuard VPN setup required'), findsOneWidget);
          await tester.tap(find.text('Open Network & VPN Settings'));
          await tester.pumpAndSettle();

          final BuildContext settingsContext = tester.element(
            find.byType(SettingsModulePage),
          );
          final Uri activeRouteUri = GoRouterState.of(settingsContext).uri;
          expect(activeRouteUri.path, OpenfinRoutePaths.settingsIntegrations);
          expect(
            activeRouteUri.queryParameters[OpenfinRoutePaths
                .settingsIntegrationsTabQueryParameter],
            OpenfinRoutePaths.settingsIntegrationsNetworkTabValue,
          );
          expect(
            find.byKey(
              const ValueKey<String>(
                'network_transport_integration_section_card',
              ),
            ),
            findsOneWidget,
          );
        }
      },
    );
  });
}
