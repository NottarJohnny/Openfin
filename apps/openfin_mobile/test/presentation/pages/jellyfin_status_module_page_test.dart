import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/presentation/pages/jellyfin_status_module_page.dart';

import '../../support/fake_mobile_jellyfin_connection_service.dart';
import '../../support/fake_mobile_seerr_connection_service.dart';

void main() {
  group('JellyfinStatusModulePageTest', () {
    const JellyfinSessionCredentials sampleJellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          deviceId: 'mobile-device-id',
          username: 'alice',
          accessToken: 'jf-mobile-token',
        );

    Widget buildModuleHarness({
      required String moduleId,
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeMobileJellyfinConnectionService connectionService,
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
      final String initialPath = moduleId == ModuleIds.series
          ? OpenfinRoutePaths.series
          : OpenfinRoutePaths.movies;

      final GoRouter router = GoRouter(
        initialLocation: initialPath,
        routes: <RouteBase>[
          GoRoute(
            path: initialPath,
            builder: (BuildContext context, GoRouterState state) {
              final Widget page = JellyfinStatusModulePage(moduleId: moduleId);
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
        key: UniqueKey(),
        overrides: [
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          jellyfinConnectionServiceProvider.overrideWithValue(
            connectionService,
          ),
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

    // Context: Both Movies (/movies) and Series (/series) observe jellyfinConnectionProvider across all 6 Jellyfin lifecycle states.
    // Expected result: Both tabs reactively render unconfigured, connecting, connected, sessionExpired, offline (with working Retry), and vaultError (with Retry).
    testWidgets('moviesAndSeries_renderAllSixConnectionStatesReactively', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final String moduleId in const <String>[
        ModuleIds.movies,
        ModuleIds.series,
      ]) {
        // 1. Unconfigured
        final EncryptedServerCredentialsVaultService emptyVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await tester.pumpWidget(
          buildModuleHarness(
            moduleId: moduleId,
            vaultService: emptyVault,
            connectionService: FakeMobileJellyfinConnectionService(),
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey<String>('unconfigured_module_$moduleId')),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Server Not Configured'), findsOneWidget);

        // 2. Connecting -> 3. Connected
        final EncryptedServerCredentialsVaultService connectedVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await connectedVault.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final Completer<ObjectResult<JellyfinSessionValidationResult>>
        connectingCompleter =
            Completer<ObjectResult<JellyfinSessionValidationResult>>();
        await tester.pumpWidget(
          buildModuleHarness(
            moduleId: moduleId,
            vaultService: connectedVault,
            connectionService: FakeMobileJellyfinConnectionService(
              validateSessionHandler: (_) => connectingCompleter.future,
            ),
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(
          find.byKey(
            ValueKey<String>('jellyfin_status_${moduleId}_connecting'),
          ),
          findsOneWidget,
        );
        expect(find.text('Restoring Jellyfin Session'), findsOneWidget);

        connectingCompleter.complete(
          const ObjectResult<JellyfinSessionValidationResult>.success(
            actionType: ResultActionType.fetch,
            data: JellyfinSessionValidationResult(
              serverInfo: JellyfinPublicSystemInfo(
                serverId: 'jf-server-1',
                serverName: 'Home Jellyfin',
                version: '10.10.3',
                productName: 'Jellyfin Server',
                isStartupWizardCompleted: true,
              ),
              userProfile: JellyfinUserProfile(
                userId: 'jf-user-1',
                username: 'alice',
                isAdministrator: false,
                hasPassword: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey<String>('jellyfin_status_${moduleId}_connected')),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Connected'), findsOneWidget);
        expect(find.text('Home Jellyfin'), findsOneWidget);

        // 4. Session Expired
        final EncryptedServerCredentialsVaultService expiredVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await expiredVault.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        await tester.pumpWidget(
          buildModuleHarness(
            moduleId: moduleId,
            vaultService: expiredVault,
            connectionService: FakeMobileJellyfinConnectionService(
              validateSessionHandler: (_) async {
                return const ObjectResult<
                  JellyfinSessionValidationResult
                >.failure(
                  actionType: ResultActionType.fetch,
                  status: ResultStatus.unauthorized,
                  error: OpenfinError(
                    code: OpenfinErrorCodes.jellyfinSessionExpired,
                    localizationKey:
                        OpenfinErrorLocalizationKeys.jellyfinSessionExpired,
                    technicalMessage: 'HTTP 401',
                  ),
                );
              },
            ),
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            ValueKey<String>('jellyfin_status_${moduleId}_session_expired'),
          ),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Session Expired'), findsOneWidget);

        // 5. Offline with Retry recovering to Connected
        final EncryptedServerCredentialsVaultService offlineVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await offlineVault.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        bool isOnline = false;
        final FakeMobileJellyfinConnectionService
        retryService = FakeMobileJellyfinConnectionService(
          validateSessionHandler: (_) async {
            if (!isOnline) {
              return const ObjectResult<
                JellyfinSessionValidationResult
              >.failure(
                actionType: ResultActionType.fetch,
                status: ResultStatus.offline,
                error: OpenfinError(
                  code: OpenfinErrorCodes.jellyfinServerUnreachable,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinServerUnreachable,
                  technicalMessage: 'Offline',
                ),
              );
            }
            return const ObjectResult<JellyfinSessionValidationResult>.success(
              actionType: ResultActionType.fetch,
              data: JellyfinSessionValidationResult(
                serverInfo: JellyfinPublicSystemInfo(
                  serverId: 'jf-server-1',
                  serverName: 'Home Jellyfin',
                  version: '10.10.3',
                  productName: 'Jellyfin Server',
                  isStartupWizardCompleted: true,
                ),
                userProfile: JellyfinUserProfile(
                  userId: 'jf-user-1',
                  username: 'alice',
                  isAdministrator: false,
                  hasPassword: true,
                ),
              ),
            );
          },
        );
        await tester.pumpWidget(
          buildModuleHarness(
            moduleId: moduleId,
            vaultService: offlineVault,
            connectionService: retryService,
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(ValueKey<String>('jellyfin_status_${moduleId}_offline')),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Server Offline'), findsOneWidget);

        isOnline = true;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(retryService.validateSessionCallCount, 2);
        expect(
          find.byKey(ValueKey<String>('jellyfin_status_${moduleId}_connected')),
          findsOneWidget,
        );

        // 6. Vault Error with Retry button
        final InMemorySecureKeyValueStore corruptedStore =
            InMemorySecureKeyValueStore();
        await corruptedStore.writeSecret(
          OpenfinSecureStorageKeys.jellyfinSessionCredentials,
          '{corrupted',
        );
        final EncryptedServerCredentialsVaultService corruptedVault =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: corruptedStore,
            );
        await tester.pumpWidget(
          buildModuleHarness(
            moduleId: moduleId,
            vaultService: corruptedVault,
            connectionService: FakeMobileJellyfinConnectionService(),
            viewportSize: const Size(1200, 800),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(
            ValueKey<String>('jellyfin_status_${moduleId}_vault_error'),
          ),
          findsOneWidget,
        );
        expect(find.text('Encrypted Keyring Unavailable'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      }
    });

    // Context: User taps the primary deep-link action button on unconfigured Movies and Series tabs.
    // Expected result: Both tabs navigate directly to /settings/integrations.
    testWidgets(
      'moviesAndSeries_deepLinkActionNavigatesToSettingsIntegrations',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final String moduleId in const <String>[
          ModuleIds.movies,
          ModuleIds.series,
        ]) {
          final List<String> navigatedRoutes = <String>[];
          final EncryptedServerCredentialsVaultService vaultService =
              EncryptedServerCredentialsVaultService(
                secureKeyValueStore: InMemorySecureKeyValueStore(),
              );

          await tester.pumpWidget(
            buildModuleHarness(
              moduleId: moduleId,
              vaultService: vaultService,
              connectionService: FakeMobileJellyfinConnectionService(),
              viewportSize: const Size(1200, 800),
              navigatedRoutes: navigatedRoutes,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Configure in Settings'));
          await tester.pumpAndSettle();

          expect(navigatedRoutes, <String>[
            OpenfinRoutePaths.settingsIntegrations,
          ]);
          expect(
            find.text('Integrations Settings Destination'),
            findsOneWidget,
          );
        }
      },
    );

    // Context: Movies and Series render inside GlassDockInsetScope(bottomInset: 100) in normal Liquid Glass and Reduced Transparency modes.
    // Expected result: Outer GlassSurfaceWidget extends full-bleed to viewport bottom behind the dock, CTA clears the dock inset, and Reduced Transparency omits BackdropFilter without overflow.
    testWidgets(
      'moviesAndSeries_fullBleedDockUnderlayExtendsBehindFloatingDockWithInternalClearance',
      (WidgetTester tester) async {
        for (final String moduleId in const <String>[
          ModuleIds.movies,
          ModuleIds.series,
        ]) {
          final EncryptedServerCredentialsVaultService vaultService =
              EncryptedServerCredentialsVaultService(
                secureKeyValueStore: InMemorySecureKeyValueStore(),
              );

          // Normal Liquid Glass mode on compact portrait (390x844).
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            buildModuleHarness(
              moduleId: moduleId,
              vaultService: vaultService,
              connectionService: FakeMobileJellyfinConnectionService(),
              viewportSize: const Size(390, 844),
              dockBottomInset: 100,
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
          expect(outerPaneRect.bottom, 844.0 - OpenfinSpacing.small);

          final Rect ctaRect = tester.getRect(
            find.text('Configure in Settings'),
          );
          expect(ctaRect.bottom, lessThanOrEqualTo(844.0 - 100.0));
          expect(find.byType(BackdropFilter), findsAtLeastNWidgets(1));

          // Reduced Transparency mode on compact and expanded viewports.
          for (final Size viewportSize in const <Size>[
            Size(390, 844),
            Size(1280, 800),
          ]) {
            tester.view.physicalSize = viewportSize;
            tester.view.devicePixelRatio = 1.0;
            await tester.pumpWidget(
              buildModuleHarness(
                moduleId: moduleId,
                vaultService: vaultService,
                connectionService: FakeMobileJellyfinConnectionService(),
                viewportSize: viewportSize,
                reducedTransparency: true,
                dockBottomInset: 100,
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
            expect(find.byType(BackdropFilter), findsNothing);
          }
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    // Context: Settings -> Integrations slot mounts both Jellyfin (priority 10) and Seerr (priority 20) sections.
    // Expected result: Jellyfin integration section card is rendered above the Seerr integration section card.
    testWidgets('settingsIntegrationsSlot_ordersJellyfinBeforeSeerr', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
            serverCredentialsVaultServiceProvider.overrideWithValue(
              vaultService,
            ),
            jellyfinConnectionServiceProvider.overrideWithValue(
              FakeMobileJellyfinConnectionService(),
            ),
            seerrConnectionServiceProvider.overrideWithValue(
              FakeMobileSeerrConnectionService(),
            ),
          ],
          child: MediaQuery(
            data: const MediaQueryData(size: Size(1200, 1200)),
            child: MaterialApp(
              theme: darkTheme,
              locale: const Locale('en'),
              supportedLocales: FeatureSettingsLocalizations.supportedLocales,
              localizationsDelegates:
                  FeatureSettingsLocalizations.localizationsDelegates,
              home: const Scaffold(
                body: GlassAmbientBackdropWidget(
                  child: SettingsModulePage(
                    requestedLocaleTag: 'en',
                    initialCategoryId: OpenfinSettingsCategoryIds.integrations,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder jellyfinCard = find.byKey(
        const ValueKey<String>('jellyfin_integration_section_card'),
      );
      final Finder seerrCard = find.byKey(
        const ValueKey<String>('seerr_integration_section_card'),
      );

      expect(jellyfinCard, findsOneWidget);
      expect(seerrCard, findsOneWidget);
      expect(
        tester.getTopLeft(jellyfinCard).dy,
        lessThan(tester.getTopLeft(seerrCard).dy),
      );
    });
  });
}
