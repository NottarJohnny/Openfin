import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_companion_onboarding_server_service.dart';
import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_network_connectivity_observer.dart';
import '../../../support/fake_seerr_connection_service.dart';
import '../../../support/fake_wireguard_tunnel_service.dart';

void main() {
  group('CompanionOnboardingDialogWidgetTest', () {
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
      required FakeCompanionOnboardingServerService serverService,
      FakeJellyfinConnectionService? jellyfinService,
      FakeSeerrConnectionService? seerrService,
    }) {
      final InMemoryKeyValueStore localStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final FakeWireguardTunnelService tunnelService =
          FakeWireguardTunnelService();
      final FakeNetworkConnectivityObserver connectivityObserver =
          FakeNetworkConnectivityObserver();
      addTearDown(() async {
        await tunnelService.dispose();
        await connectivityObserver.disposeObserver();
      });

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
          wireguardProfileVaultServiceProvider.overrideWithValue(
            EncryptedWireguardProfileVaultService(
              secureKeyValueStore: secureStore,
            ),
          ),
          wireguardTunnelServiceProvider.overrideWithValue(tunnelService),
          jellyfinConnectionServiceProvider.overrideWithValue(
            jellyfinService ?? FakeJellyfinConnectionService(),
          ),
          seerrConnectionServiceProvider.overrideWithValue(
            seerrService ?? FakeSeerrConnectionService(),
          ),
          companionOnboardingServerServiceProvider.overrideWithValue(
            serverService,
          ),
          networkConnectivityObserverProvider.overrideWithValue(
            connectivityObserver,
          ),
          companionOnboardingProvider.overrideWith(
            () => CompanionOnboardingNotifier(
              countdownTickInterval: const Duration(seconds: 60),
            ),
          ),
        ],
      );
    }

    // Context: Phone Companion modal mounts and starts an ephemeral LAN session on TV.
    // Expected result: Displays GlassQrCodeCardWidget, readable fallback pairing URL, countdown badge, LAN privacy notice, and respects Openfin's <= 2 BackdropFilter budget.
    testWidgets('build_waitingState_rendersQrCodeFallbackUrlAndPrivacyNotice', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final FakeCompanionOnboardingServerService serverService =
          FakeCompanionOnboardingServerService();
      addTearDown(serverService.dispose);
      final ProviderContainer container = createContainer(
        serverService: serverService,
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        createDialogHarness(
          container: container,
          child: const CompanionOnboardingDialogWidget(),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('companion_onboarding_dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('companion_onboarding_qr_card')),
        findsOneWidget,
      );
      expect(find.byType(GlassQrCodeCardWidget), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('companion_onboarding_fallback_url')),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('companion_onboarding_countdown_badge'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          const ValueKey<String>('companion_onboarding_privacy_notice'),
        ),
        findsOneWidget,
      );
      expect(
        find.byType(BackdropFilter).evaluate().length,
        lessThanOrEqualTo(2),
      );

      final ModuleErrorBoundaryWidget boundary = tester
          .widget<ModuleErrorBoundaryWidget>(
            find.byType(ModuleErrorBoundaryWidget),
          );
      expect(boundary.moduleId, 'settings.onboarding.phone_companion');

      await container
          .read(companionOnboardingProvider.notifier)
          .cancelSession();
      await tester.pump();
    });

    // Context: Phone submits a Jellyfin Web URL without credentials, completing automated onboarding with staged endpoints.
    // Expected result: Renders the Jellyfin GlassStepProgressRowWidget and an autofocused "Sign in with Quick Connect" handoff CTA that invokes onContinueWithQuickConnect when activated.
    testWidgets(
      'build_completedWithStagedJellyfinUrl_showsAutofocusedQuickConnectHandoffButton',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        addTearDown(serverService.dispose);
        final ProviderContainer container = createContainer(
          serverService: serverService,
        );
        addTearDown(container.dispose);

        bool didTriggerQuickConnectHandoff = false;

        await tester.pumpWidget(
          createDialogHarness(
            container: container,
            child: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    CompanionOnboardingDialogWidget.show(
                      context: context,
                      onContinueWithQuickConnect: () {
                        didTriggerQuickConnectHandoff = true;
                      },
                    ),
                  );
                },
                child: const Text('Launch Companion'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Launch Companion'));
        await tester.pumpAndSettle();

        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;
        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              jellyfin: CompanionJellyfinSubmission(
                webServerUrl: 'https://jellyfin.example.com',
                useSameUrlForVpn: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('companion_apply_step_jellyfin')),
          findsOneWidget,
        );
        expect(find.byType(GlassStepProgressRowWidget), findsOneWidget);

        final Finder handoffButtonFinder = find.byKey(
          const ValueKey<String>('companion_continue_quick_connect_button'),
        );
        expect(handoffButtonFinder, findsOneWidget);
        final GlassActionButtonWidget handoffButton = tester
            .widget<GlassActionButtonWidget>(handoffButtonFinder);
        expect(handoffButton.autofocus, isTrue);

        await tester.tap(handoffButtonFinder);
        await tester.pumpAndSettle();

        expect(didTriggerQuickConnectHandoff, isTrue);
        expect(
          find.byKey(const ValueKey<String>('companion_onboarding_dialog')),
          findsNothing,
        );
      },
    );

    // Context: An unexpected build exception occurs inside the Phone Companion onboarding ModuleErrorBoundaryWidget alongside a healthy sibling Settings dialog control.
    // Expected result: ModuleErrorBoundaryWidget catches the exception cleanly, renders the Glass fallback card, reports the moduleId, and keeps sibling UI intact without crashing.
    testWidgets('build_errorInChild_caughtByModuleErrorBoundary', (
      WidgetTester tester,
    ) async {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );
      final List<String> reportedModules = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                ModuleErrorBoundaryWidget(
                  moduleId: 'settings.onboarding.phone_companion',
                  moduleName: 'Configure from Phone',
                  fallbackTitle: 'Section unavailable',
                  fallbackMessage: 'Companion onboarding failed cleanly.',
                  retryLabel: 'Retry',
                  onError: (String moduleId, Object error, StackTrace stack) {
                    reportedModules.add(moduleId);
                  },
                  builder: (BuildContext context) {
                    throw StateError('Simulated companion modal render crash');
                  },
                ),
                const Text('Healthy Settings Footer Sibling'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(reportedModules, <String>['settings.onboarding.phone_companion']);
      expect(
        find.byKey(
          const ValueKey<String>(
            'module_error_fallback_settings.onboarding.phone_companion',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Section unavailable'), findsOneWidget);
      expect(find.text('Healthy Settings Footer Sibling'), findsOneWidget);
    });

    // Context: Phone Companion modal is pushed onto a Navigator and actively waiting for phone submission, then an external reset (live feature-flag OFF) transitions phase back to idle.
    // Expected result: The dialog automatically pops itself cleanly instead of stranding the user on a spinner, stops the LAN server, and throws zero exceptions.
    testWidgets(
      'build_externalIdleResetWhileWaiting_autoDismissesDialogCleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        addTearDown(serverService.dispose);
        final ProviderContainer container = createContainer(
          serverService: serverService,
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
                    CompanionOnboardingDialogWidget.show(context: context),
                  );
                },
                child: const Text('Launch Companion'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Launch Companion'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('companion_onboarding_dialog')),
          findsOneWidget,
        );
        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.waitingForPhone,
        );

        // Trigger external cancellation via live feature-flag toggle OFF.
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          container.read(companionOnboardingProvider).phase,
          CompanionOnboardingPhase.idle,
        );
        expect(serverService.activeSession, isNull);
        expect(
          find.byKey(const ValueKey<String>('companion_onboarding_dialog')),
          findsNothing,
        );
      },
    );

    // Context: Phone submits a Seerr Web URL only (without credentials) while TV is unconfigured.
    // Expected result: Renders the Seerr GlassStepProgressRowWidget with concise "URL Saved" badge and Seerr sign-in detail copy, never displaying "Ready for Quick Connect" or the Quick Connect handoff button.
    testWidgets(
      'build_completedWithStagedSeerrUrlOnly_rendersUrlSavedBadgeAndSignInDetail',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 720);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final FakeCompanionOnboardingServerService serverService =
            FakeCompanionOnboardingServerService();
        addTearDown(serverService.dispose);
        final ProviderContainer container = createContainer(
          serverService: serverService,
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createDialogHarness(
            container: container,
            child: Builder(
              builder: (BuildContext context) => ElevatedButton(
                onPressed: () {
                  unawaited(
                    CompanionOnboardingDialogWidget.show(context: context),
                  );
                },
                child: const Text('Launch Companion'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Launch Companion'));
        await tester.pumpAndSettle();

        final String sessionId = container
            .read(companionOnboardingProvider)
            .session!
            .sessionId;
        serverService.emitEvent(
          CompanionPayloadSubmittedEvent(
            sessionId: sessionId,
            payload: const CompanionSubmittedPayload(
              seerr: CompanionSeerrSubmission(
                webServerUrl: 'https://seerr.example.com',
                useSameUrlForVpn: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder seerrStepFinder = find.byKey(
          const ValueKey<String>('companion_apply_step_seerr'),
        );
        expect(seerrStepFinder, findsOneWidget);
        final GlassStepProgressRowWidget seerrStepRow = tester
            .widget<GlassStepProgressRowWidget>(seerrStepFinder);
        expect(seerrStepRow.statusLabel, 'URL Saved');
        expect(seerrStepRow.detail, 'URL Saved — Sign-in Required');
        expect(find.textContaining('Ready for Quick Connect'), findsNothing);
        expect(
          find.byKey(
            const ValueKey<String>('companion_continue_quick_connect_button'),
          ),
          findsNothing,
        );

        await container
            .read(companionOnboardingProvider.notifier)
            .cancelSession();
        await tester.pumpAndSettle();
      },
    );
  });
}
