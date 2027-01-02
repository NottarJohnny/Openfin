import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('JellyfinQuickConnectDialogWidgetTest', () {
    Widget createDialogHarness({
      required ProviderContainer container,
      required Widget child,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return UncontrolledProviderScope(
        container: container,
        child: OpenfinLayoutScope(
          formFactor: OpenfinFormFactor.tv,
          child: MaterialApp(
            theme: darkTheme,
            locale: const Locale('en'),
            supportedLocales: FeatureSettingsLocalizations.supportedLocales,
            localizationsDelegates:
                FeatureSettingsLocalizations.localizationsDelegates,
            home: Scaffold(body: Center(child: child)),
          ),
        ),
      );
    }

    ProviderContainer createContainer({
      required FakeJellyfinConnectionService connectionService,
      JellyfinQuickConnectNotifier Function()? notifierBuilder,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final FakeWireguardTunnelService tunnelService =
          FakeWireguardTunnelService();
      addTearDown(tunnelService.dispose);
      return ProviderContainer(
        overrides: [
          openfinAppPlatformProvider.overrideWithValue(OpenfinAppPlatform.tv),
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
            connectionService,
          ),
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          if (notifierBuilder != null)
            jellyfinQuickConnectProvider.overrideWith(notifierBuilder),
        ],
      );
    }

    // Context: Quick Connect dialog starts against an enabled Jellyfin server returning code "482915".
    // Expected result: Displays grouped 6-digit code "482 915", countdown badge, waiting status, Cancel button, and cancels session cleanly when Cancel is tapped.
    testWidgets(
      'build_waitingState_displaysGrouped6DigitCodeCountdownAndCancel',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();
        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          notifierBuilder: () => JellyfinQuickConnectNotifier(
            pollInterval: const Duration(seconds: 60),
            countdownTickInterval: const Duration(seconds: 60),
          ),
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createDialogHarness(
            container: container,
            child: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    JellyfinQuickConnectDialogWidget.show(
                      context: context,
                      rawWebServerUrl: 'https://jellyfin.example.com',
                    ),
                  );
                },
                child: const Text('Open Quick Connect'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Quick Connect'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_dialog')),
          findsOneWidget,
        );
        expect(find.byType(GlassPairingCodeDisplayWidget), findsOneWidget);
        expect(find.text('482 915'), findsOneWidget);
        expect(find.textContaining('05:00'), findsOneWidget);
        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_quick_connect_cancel_button'),
          ),
          findsOneWidget,
        );
        expect(
          container
              .read(jellyfinQuickConnectProvider.notifier)
              .hasActiveSecretInMemory,
          isTrue,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>('jellyfin_quick_connect_cancel_button'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_dialog')),
          findsNothing,
        );
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.idle,
        );
        expect(
          container
              .read(jellyfinQuickConnectProvider.notifier)
              .hasActiveSecretInMemory,
          isFalse,
        );
      },
    );

    // Context: Jellyfin server reports Quick Connect is disabled when initiating from the dialog.
    // Expected result: Renders the localized disabled-on-server notice banner and "Use Username & Password" fallback button that closes the dialog cleanly.
    testWidgets('build_disabledOnServer_rendersFallbackToPasswordLogin', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final FakeJellyfinConnectionService connectionService =
          FakeJellyfinConnectionService(
            initiateQuickConnectHandler: (_) async {
              return const ObjectResult<JellyfinQuickConnectInitiation>.failure(
                actionType: ResultActionType.authenticate,
                error: OpenfinError(
                  code: OpenfinErrorCodes.jellyfinQuickConnectDisabled,
                  localizationKey:
                      OpenfinErrorLocalizationKeys.jellyfinQuickConnectDisabled,
                  technicalMessage: 'Disabled on server',
                ),
              );
            },
          );
      final ProviderContainer container = createContainer(
        connectionService: connectionService,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        createDialogHarness(
          container: container,
          child: Builder(
            builder: (BuildContext context) => ElevatedButton(
              onPressed: () {
                unawaited(
                  JellyfinQuickConnectDialogWidget.show(
                    context: context,
                    rawWebServerUrl: 'https://jellyfin.example.com',
                  ),
                );
              },
              child: const Text('Open Quick Connect'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Quick Connect'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey<String>('jellyfin_quick_connect_disabled_banner'),
        ),
        findsOneWidget,
      );
      final Finder fallbackButton = find.byKey(
        const ValueKey<String>('jellyfin_quick_connect_use_password_button'),
      );
      expect(fallbackButton, findsOneWidget);

      await tester.tap(fallbackButton);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('jellyfin_quick_connect_dialog')),
        findsNothing,
      );
    });

    // Context: Quick Connect session expires after reaching zero countdown seconds, then user taps Generate New Code.
    // Expected result: Renders the expired banner and Generate New Code button; tapping Generate New Code re-initiates and displays a fresh 6-digit code.
    testWidgets('build_expiredState_offersGenerateNewCode', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      int initiateAttempts = 0;
      final FakeJellyfinConnectionService connectionService =
          FakeJellyfinConnectionService(
            initiateQuickConnectHandler: (_) async {
              initiateAttempts++;
              return ObjectResult<JellyfinQuickConnectInitiation>.success(
                actionType: ResultActionType.authenticate,
                data: JellyfinQuickConnectInitiation(
                  code: initiateAttempts == 1 ? '111222' : '999888',
                  secret: 'qc-secret-$initiateAttempts',
                  isAuthenticated: false,
                  serverInfo: const JellyfinPublicSystemInfo(
                    serverId: 'jf-server-1',
                    serverName: 'Home Jellyfin',
                    version: '10.10.3',
                    productName: 'Jellyfin Server',
                    isStartupWizardCompleted: true,
                  ),
                ),
              );
            },
          );
      final ProviderContainer container = createContainer(
        connectionService: connectionService,
        notifierBuilder: () => JellyfinQuickConnectNotifier(
          pollInterval: const Duration(seconds: 60),
          sessionTtl: const Duration(seconds: 1),
          countdownTickInterval: const Duration(milliseconds: 50),
        ),
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        createDialogHarness(
          container: container,
          child: const JellyfinQuickConnectDialogWidget(
            rawWebServerUrl: 'https://jellyfin.example.com',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.text('111 222'), findsOneWidget);

      // Advance deterministic FakeAsync clock past the 1-tick expiry.
      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();

      expect(
        find.byKey(
          const ValueKey<String>('jellyfin_quick_connect_expired_banner'),
        ),
        findsOneWidget,
      );
      final Finder regenerateButton = find.byKey(
        const ValueKey<String>('jellyfin_quick_connect_regenerate_button'),
      );
      expect(regenerateButton, findsOneWidget);

      await tester.tap(regenerateButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));

      expect(initiateAttempts, 2);
      expect(find.text('999 888'), findsOneWidget);

      // Clean up active timer before test exits.
      container.read(jellyfinQuickConnectProvider.notifier).cancelSession();
      await tester.pump();
    });

    // Context: Jellyfin Quick Connect modal is pushed onto a Navigator and waiting for approval, then an external reset (live capability.jellyfin.quick_connect toggle OFF) transitions phase to idle.
    // Expected result: The modal automatically pops cleanly, wipes the ephemeral secret from memory, and throws zero widget exceptions.
    testWidgets(
      'build_externalIdleResetWhileWaiting_autoDismissesDialogCleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();
        final ProviderContainer container = createContainer(
          connectionService: connectionService,
          notifierBuilder: () => JellyfinQuickConnectNotifier(
            pollInterval: const Duration(seconds: 60),
            countdownTickInterval: const Duration(seconds: 60),
          ),
        );
        addTearDown(container.dispose);

        await container.read(featureFlagsProvider.notifier).loadFlags();

        await tester.pumpWidget(
          createDialogHarness(
            container: container,
            child: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    JellyfinQuickConnectDialogWidget.show(
                      context: context,
                      rawWebServerUrl: 'https://jellyfin.example.com',
                    ),
                  );
                },
                child: const Text('Open Quick Connect'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Quick Connect'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_dialog')),
          findsOneWidget,
        );
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.waitingForApproval,
        );
        expect(
          container
              .read(jellyfinQuickConnectProvider.notifier)
              .hasActiveSecretInMemory,
          isTrue,
        );

        // Trigger external cancellation via live feature-flag toggle OFF.
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityJellyfinQuickConnect,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          container.read(jellyfinQuickConnectProvider).phase,
          JellyfinQuickConnectPhase.idle,
        );
        expect(
          container
              .read(jellyfinQuickConnectProvider.notifier)
              .hasActiveSecretInMemory,
          isFalse,
        );
        expect(
          find.byKey(const ValueKey<String>('jellyfin_quick_connect_dialog')),
          findsNothing,
        );
      },
    );
  });
}
