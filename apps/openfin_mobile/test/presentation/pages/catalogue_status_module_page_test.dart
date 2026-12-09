import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/presentation/pages/catalogue_status_module_page.dart';

import '../../support/fake_mobile_seerr_connection_service.dart';

void main() {
  group('CatalogueStatusModulePageTest', () {
    const SeerrSessionCredentials sampleSeerrCredentials =
        SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice',
          sessionCredential: 'connect.sid=s%3Acatalogue-cookie',
        );

    Widget buildCatalogueHarness({
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeMobileSeerrConnectionService connectionService,
      required Size viewportSize,
      bool reducedTransparency = false,
      double? dockBottomInset,
      List<String>? navigatedRoutes,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );

      final GoRouter router = GoRouter(
        initialLocation: OpenfinRoutePaths.catalogue,
        routes: <RouteBase>[
          GoRoute(
            path: OpenfinRoutePaths.catalogue,
            builder: (BuildContext context, GoRouterState state) {
              const Widget page = CatalogueStatusModulePage();
              return Scaffold(
                body: GlassAmbientBackdropWidget(
                  child: dockBottomInset != null
                      ? GlassDockInsetScope(
                          bottomInset: dockBottomInset,
                          child: page,
                        )
                      : page,
                ),
              );
            },
          ),
          GoRoute(
            path: OpenfinRoutePaths.settingsIntegrations,
            builder: (BuildContext context, GoRouterState state) {
              navigatedRoutes?.add(OpenfinRoutePaths.settingsIntegrations);
              return const Scaffold(
                body: Text('Integrations Settings Destination'),
              );
            },
          ),
        ],
      );

      return ProviderScope(
        overrides: [
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          seerrConnectionServiceProvider.overrideWithValue(connectionService),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: viewportSize),
          child: MaterialApp.router(
            theme: darkTheme,
            locale: const Locale('en'),
            supportedLocales: OpenfinMobileLocalizations.supportedLocales,
            localizationsDelegates:
                OpenfinMobileLocalizations.localizationsDelegates,
            routerConfig: router,
          ),
        ),
      );
    }

    // Context: Seerr has no persisted credentials in the encrypted vault.
    // Expected result: Renders unconfigured status panel with Configure in Settings CTA routing to /settings/integrations.
    testWidgets(
      'build_unconfiguredState_rendersConfigureCtaToSettingsIntegrations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<String> navigatedRoutes = <String>[];
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeMobileSeerrConnectionService connectionService =
            FakeMobileSeerrConnectionService();

        await tester.pumpWidget(
          buildCatalogueHarness(
            vaultService: vaultService,
            connectionService: connectionService,
            viewportSize: const Size(1200, 800),
            navigatedRoutes: navigatedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('unconfigured_module_catalogue')),
          findsOneWidget,
        );
        expect(find.text('Seerr Server Not Configured'), findsOneWidget);
        expect(find.text('Configure in Settings'), findsOneWidget);

        await tester.tap(find.text('Configure in Settings'));
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[
          OpenfinRoutePaths.settingsIntegrations,
        ]);
        expect(find.text('Integrations Settings Destination'), findsOneWidget);
      },
    );

    // Context: Persisted Seerr credentials fail validation with HTTP 401 (seerrSessionExpired).
    // Expected result: Renders Session Expired panel with Reconnect in Settings CTA routing to /settings/integrations.
    testWidgets(
      'build_sessionExpiredState_rendersReconnectCtaToSettingsIntegrations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<String> navigatedRoutes = <String>[];
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );

        final FakeMobileSeerrConnectionService connectionService =
            FakeMobileSeerrConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<SeerrSessionValidationResult>.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.unauthorized,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.seerrSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrSessionExpired,
                    technicalMessage: 'HTTP 401',
                  ),
                );
              },
            );

        await tester.pumpWidget(
          buildCatalogueHarness(
            vaultService: vaultService,
            connectionService: connectionService,
            viewportSize: const Size(1200, 800),
            navigatedRoutes: navigatedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('catalogue_status_session_expired'),
          ),
          findsOneWidget,
        );
        expect(find.text('Session Expired'), findsOneWidget);
        expect(find.text('Seerr Session Expired'), findsOneWidget);
        expect(find.text('Reconnect in Settings'), findsOneWidget);

        await tester.tap(find.text('Reconnect in Settings'));
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[
          OpenfinRoutePaths.settingsIntegrations,
        ]);
      },
    );

    // Context: Persisted Seerr server is unreachable on startup, then comes back online when the user taps Retry.
    // Expected result: Renders Offline panel with Retry and Open Integrations Settings actions, and tapping Retry re-validates and transitions to Connected.
    testWidgets('build_offlineState_rendersRetryAndSettingsActions', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );
      await vaultService.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: sampleSeerrCredentials),
      );

      bool isServerReachable = false;
      final FakeMobileSeerrConnectionService connectionService =
          FakeMobileSeerrConnectionService(
            validateSessionHandler: (_) async {
              if (!isServerReachable) {
                return const ObjectResult<SeerrSessionValidationResult>.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.offline,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.seerrServerUnreachable,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.seerrServerUnreachable,
                    technicalMessage: 'Offline',
                  ),
                );
              }
              return const ObjectResult<SeerrSessionValidationResult>.success(
                actionType: ResultActionType.fetch,
                data: SeerrSessionValidationResult(
                  serverStatus: SeerrServerStatus(version: '2.5.0'),
                  userProfile: SeerrUserProfile(
                    userId: '42',
                    username: 'alice',
                    permissions: 32,
                  ),
                ),
              );
            },
          );

      await tester.pumpWidget(
        buildCatalogueHarness(
          vaultService: vaultService,
          connectionService: connectionService,
          viewportSize: const Size(1200, 800),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('catalogue_status_offline')),
        findsOneWidget,
      );
      expect(find.text('Offline'), findsOneWidget);
      expect(find.text('Seerr Server Offline'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Open Integrations Settings'), findsOneWidget);

      isServerReachable = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(connectionService.validateSessionCallCount, 2);
      expect(
        find.byKey(const ValueKey<String>('catalogue_status_connected')),
        findsOneWidget,
      );
      expect(find.text('Seerr Connected'), findsOneWidget);
    });

    // Context: Seerr session is valid and Jellyfin credentials are completely unconfigured in the vault.
    // Expected result: Renders Connected panel displaying Seerr server URL, user, and version independently of Jellyfin.
    testWidgets(
      'build_connectedState_rendersServerSummaryIndependentOfJellyfin',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );
        final FakeMobileSeerrConnectionService connectionService =
            FakeMobileSeerrConnectionService();

        await tester.pumpWidget(
          buildCatalogueHarness(
            vaultService: vaultService,
            connectionService: connectionService,
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('catalogue_status_connected')),
          findsOneWidget,
        );
        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('Seerr Connected'), findsOneWidget);
        expect(find.text('https://seerr.example.com'), findsOneWidget);
        expect(find.text('alice'), findsOneWidget);
        expect(find.text('2.5.0'), findsOneWidget);
        expect(find.text('Manage in Settings'), findsOneWidget);
      },
    );

    // Context: CatalogueStatusModulePage renders across compact portrait (390x844) and expanded landscape (1280x800) viewports with Reduced Transparency enabled.
    // Expected result: Renders cleanly without layout overflow or Flutter errors and omits BackdropFilter under Reduced Transparency.
    testWidgets(
      'build_compactAndExpandedViewportsWithReducedTransparency_rendersWithoutOverflow',
      (WidgetTester tester) async {
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveSeerrCredentials(
          const SaveSeerrCredentialsRequest(
            credentials: sampleSeerrCredentials,
          ),
        );
        final FakeMobileSeerrConnectionService connectionService =
            FakeMobileSeerrConnectionService();

        for (final Size viewportSize in const <Size>[
          Size(390, 844),
          Size(1280, 800),
        ]) {
          tester.view.physicalSize = viewportSize;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            buildCatalogueHarness(
              vaultService: vaultService,
              connectionService: connectionService,
              viewportSize: viewportSize,
              reducedTransparency: true,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.byType(BackdropFilter), findsNothing);
          expect(
            find.byKey(const ValueKey<String>('catalogue_status_connected')),
            findsOneWidget,
          );
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    // Context: CatalogueStatusModulePage renders in unconfigured state inside GlassDockInsetScope(bottomInset: 100) on a compact portrait viewport (390x844).
    // Expected result: Outer GlassSurfaceWidget extends full-bleed to 844.0 beneath the dock while the "Configure in Settings" CTA sits cleanly above 844.0 - 100.0 and remains tappable.
    testWidgets(
      'build_withDockInsetScope_extendsOuterGlassPaneBeneathDockAndKeepsCtaAboveDock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<String> navigatedRoutes = <String>[];
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeMobileSeerrConnectionService connectionService =
            FakeMobileSeerrConnectionService();

        await tester.pumpWidget(
          buildCatalogueHarness(
            vaultService: vaultService,
            connectionService: connectionService,
            viewportSize: const Size(390, 844),
            dockBottomInset: 100,
            navigatedRoutes: navigatedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        final Rect outerPaneRect = tester.getRect(
          find
              .descendant(
                of: find.byType(GlassSinglePaneScaffold),
                matching: find.byType(GlassSurfaceWidget),
              )
              .first,
        );
        expect(outerPaneRect.bottom, 844.0);

        final Finder ctaFinder = find.text('Configure in Settings');
        final Rect ctaRect = tester.getRect(ctaFinder);
        expect(ctaRect.bottom, lessThanOrEqualTo(844.0 - 100.0));

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[
          OpenfinRoutePaths.settingsIntegrations,
        ]);
        expect(find.text('Integrations Settings Destination'), findsOneWidget);
      },
    );
  });
}
