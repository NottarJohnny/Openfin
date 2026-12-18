import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_jellyfin_connection_service.dart';
import '../../../support/fake_seerr_connection_service.dart';

void main() {
  group('JellyfinIntegrationSectionWidgetTest', () {
    const JellyfinSessionCredentials sampleJellyfinCredentials =
        JellyfinSessionCredentials(
          serverUrl: 'https://jellyfin.example.com',
          serverId: 'jf-server-1',
          userId: 'jf-user-1',
          deviceId: 'stable-device-id-001',
          username: 'alice',
          accessToken: 'jf-stored-token-123',
        );

    Widget buildSettingsHarness({
      required InMemoryKeyValueStore keyValueStore,
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeJellyfinConnectionService jellyfinConnectionService,
      FakeSeerrConnectionService? seerrConnectionService,
      Locale locale = const Locale('en'),
      Size viewportSize = const Size(1200, 800),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return ProviderScope(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(keyValueStore),
          serverCredentialsVaultServiceProvider.overrideWithValue(vaultService),
          jellyfinConnectionServiceProvider.overrideWithValue(
            jellyfinConnectionService,
          ),
          seerrConnectionServiceProvider.overrideWithValue(
            seerrConnectionService ?? FakeSeerrConnectionService(),
          ),
        ],
        child: MediaQuery(
          data: MediaQueryData(size: viewportSize),
          child: MaterialApp(
            theme: darkTheme,
            locale: locale,
            supportedLocales: FeatureSettingsLocalizations.supportedLocales,
            localizationsDelegates:
                FeatureSettingsLocalizations.localizationsDelegates,
            home: Scaffold(
              body: GlassAmbientBackdropWidget(
                child: SettingsModulePage(
                  requestedLocaleTag: locale.languageCode,
                  initialCategoryId: OpenfinSettingsCategoryIds.integrations,
                  initialIntegrationTab: 'jellyfin',
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: User submits a cleartext http:// URL and an empty password in the Jellyfin sign-in form.
    // Expected result: Displays localized inline validation errors for both URL and password without calling authenticate().
    testWidgets(
      'submit_cleartextHttpOrEmptyPassword_showsInlineValidationErrors',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            jellyfinConnectionService: connectionService,
          ),
        );
        await tester.pumpAndSettle();

        final Finder serverUrlField = find.descendant(
          of: find.byKey(const ValueKey<String>('jellyfin_server_url_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(serverUrlField);
        await tester.enterText(serverUrlField, 'http://jellyfin.example.com');

        final Finder usernameField = find.descendant(
          of: find.byKey(const ValueKey<String>('jellyfin_username_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(usernameField);
        await tester.enterText(usernameField, 'alice');

        final Finder submitButton = find.byKey(
          const ValueKey<String>('jellyfin_submit_button'),
        );
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Unencrypted http:// URLs are blocked for security. '
            'Use https:// (or omit the scheme to connect over HTTPS).',
          ),
          findsOneWidget,
        );
        expect(find.text('Enter your password.'), findsOneWidget);
        expect(connectionService.authenticateCalls, isEmpty);
      },
    );

    // Context: User enters valid Jellyfin server URL, username, and password and taps Connect.
    // Expected result: Transitions to the Connected summary showing server metadata and clears the transient password.
    testWidgets(
      'connect_validCredentials_displaysConnectedSummaryAndClearsPassword',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            jellyfinConnectionService: connectionService,
          ),
        );
        await tester.pumpAndSettle();

        final Finder serverUrlField = find.descendant(
          of: find.byKey(const ValueKey<String>('jellyfin_server_url_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(serverUrlField);
        await tester.enterText(serverUrlField, 'jellyfin.example.com');

        final Finder usernameField = find.descendant(
          of: find.byKey(const ValueKey<String>('jellyfin_username_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(usernameField);
        await tester.enterText(usernameField, 'alice');

        final Finder passwordField = find.descendant(
          of: find.byKey(const ValueKey<String>('jellyfin_password_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(passwordField);
        await tester.enterText(passwordField, 'secret-password');

        final Finder submitButton = find.byKey(
          const ValueKey<String>('jellyfin_submit_button'),
        );
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        final Finder jellyfinCard = find.byKey(
          const ValueKey<String>('jellyfin_integration_section_card'),
        );
        expect(
          find.descendant(of: jellyfinCard, matching: find.text('Connected')),
          findsOneWidget,
        );
        expect(find.text('Home Jellyfin'), findsOneWidget);
        expect(find.text('https://jellyfin.example.com'), findsOneWidget);
        expect(find.text('alice'), findsOneWidget);
        expect(find.text('10.10.3'), findsOneWidget);
        expect(find.text('secret-password'), findsNothing);
      },
    );

    // Context: Jellyfin is connected and the user taps Disconnect then confirms in the GlassConfirmationDialogWidget.
    // Expected result: Clears Jellyfin credentials from the vault and returns the section to the unconfigured sign-in form.
    testWidgets('disconnect_confirmedViaDialog_returnsToUnconfiguredForm', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: InMemorySecureKeyValueStore(),
          );
      await vaultService.saveJellyfinCredentials(
        const SaveJellyfinCredentialsRequest(
          credentials: sampleJellyfinCredentials,
        ),
      );
      final FakeJellyfinConnectionService connectionService =
          FakeJellyfinConnectionService();

      await tester.pumpWidget(
        buildSettingsHarness(
          keyValueStore: keyValueStore,
          vaultService: vaultService,
          jellyfinConnectionService: connectionService,
        ),
      );
      await tester.pumpAndSettle();

      final Finder disconnectButton = find.byKey(
        const ValueKey<String>('jellyfin_disconnect_button'),
      );
      await tester.ensureVisible(disconnectButton);
      await tester.tap(disconnectButton);
      await tester.pumpAndSettle();

      expect(find.text('Disconnect Jellyfin?'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Disconnect'),
        ),
      );
      await tester.pumpAndSettle();

      final Finder jellyfinCard = find.byKey(
        const ValueKey<String>('jellyfin_integration_section_card'),
      );
      expect(
        find.descendant(
          of: jellyfinCard,
          matching: find.text('Not Configured'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('jellyfin_submit_button')),
        findsOneWidget,
      );

      final ObjectResult<JellyfinSessionCredentials?> vaultAfter =
          await vaultService.getJellyfinCredentials(
            const GetJellyfinCredentialsRequest(),
          );
      expect(vaultAfter.data, isNull);
    });

    // Context: Persisted Jellyfin credentials fail startup validation with HTTP 401 (jellyfinSessionExpired).
    // Expected result: Renders Session Expired badge and banner, pre-fills Server URL and Username, leaves Password empty, and shows Reconnect button.
    testWidgets(
      'sessionExpired_preFillsServerUrlAndUsernameWithEmptyPassword',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final FakeJellyfinConnectionService
        connectionService = FakeJellyfinConnectionService(
          validateSessionHandler: (_) async {
            return const ObjectResult<JellyfinSessionValidationResult>.failure(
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
        );

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            jellyfinConnectionService: connectionService,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('jellyfin_session_expired_banner')),
          findsOneWidget,
        );
        expect(find.text('Session Expired'), findsOneWidget);
        expect(find.text('Reconnect'), findsOneWidget);

        final TextField serverUrlField = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('jellyfin_server_url_field')),
            matching: find.byType(TextField),
          ),
        );
        final TextField usernameField = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('jellyfin_username_field')),
            matching: find.byType(TextField),
          ),
        );
        final TextField passwordField = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('jellyfin_password_field')),
            matching: find.byType(TextField),
          ),
        );

        expect(serverUrlField.controller?.text, 'https://jellyfin.example.com');
        expect(usernameField.controller?.text, 'alice');
        expect(passwordField.controller?.text, isEmpty);
      },
    );

    // Context: Feature flag settings.integration.jellyfin is toggled OFF and then back ON live while Jellyfin credentials exist in the vault.
    // Expected result: Disabling hides the Jellyfin card without clearing the vault; re-enabling restores the connected Jellyfin card.
    testWidgets(
      'featureFlagToggleOffAndOn_hidesAndRestoresSectionWithoutClearingVault',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
        final EncryptedServerCredentialsVaultService vaultService =
            EncryptedServerCredentialsVaultService(
              secureKeyValueStore: InMemorySecureKeyValueStore(),
            );
        await vaultService.saveJellyfinCredentials(
          const SaveJellyfinCredentialsRequest(
            credentials: sampleJellyfinCredentials,
          ),
        );
        final FakeJellyfinConnectionService connectionService =
            FakeJellyfinConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            jellyfinConnectionService: connectionService,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsOneWidget,
        );

        // Open Modules & Feature Flags -> Sections tab and toggle settings.integration.jellyfin OFF.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
        );
        await tester.pumpAndSettle();

        final Finder jellyfinFlagSwitch = find.byKey(
          const ValueKey<String>(
            'feature_flag_switch_${FeatureFlagIds.settingsIntegrationJellyfin}',
          ),
        );
        await tester.ensureVisible(jellyfinFlagSwitch);
        await tester.tap(jellyfinFlagSwitch);
        await tester.pumpAndSettle();

        // Return to Integrations: Jellyfin card must be hidden while vault stays intact.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_integrations')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey<String>('jellyfin_integration_section_card'),
          ),
          findsNothing,
        );
        final ObjectResult<JellyfinSessionCredentials?> vaultWhileOff =
            await vaultService.getJellyfinCredentials(
              const GetJellyfinCredentialsRequest(),
            );
        expect(vaultWhileOff.data, sampleJellyfinCredentials);

        // Toggle settings.integration.jellyfin back ON and verify card returns.
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_modules')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(jellyfinFlagSwitch);
        await tester.tap(jellyfinFlagSwitch);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_category_integrations')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'settings_integrations_tab_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Finder jellyfinCard = find.byKey(
          const ValueKey<String>('jellyfin_integration_section_card'),
        );
        expect(jellyfinCard, findsOneWidget);
        expect(
          find.descendant(of: jellyfinCard, matching: find.text('Connected')),
          findsOneWidget,
        );
      },
    );

    // Context: A Jellyfin integration slot section throws an unexpected build error inside ModuleErrorBoundaryWidget next to a healthy sibling section.
    // Expected result: ModuleErrorBoundaryWidget isolates the failure into its fallback card while keeping the sibling section rendered without crashing.
    testWidgets('moduleErrorBoundary_isolatesSectionFailure', (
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
                  moduleId: SettingsModuleManifest.jellyfinIntegrationSectionId,
                  moduleName: 'Jellyfin',
                  fallbackTitle: 'Section unavailable',
                  fallbackMessage: 'Isolated section failure.',
                  retryLabel: 'Retry',
                  onError: (String moduleId, Object error, StackTrace stack) {
                    reportedModules.add(moduleId);
                  },
                  builder: (BuildContext context) {
                    throw StateError('Simulated Jellyfin UI crash');
                  },
                ),
                const Text('Healthy Sibling Seerr Section'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(reportedModules, <String>[
        SettingsModuleManifest.jellyfinIntegrationSectionId,
      ]);
      expect(
        find.byKey(
          const ValueKey<String>(
            'module_error_fallback_${SettingsModuleManifest.jellyfinIntegrationSectionId}',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Section unavailable'), findsOneWidget);
      expect(find.text('Healthy Sibling Seerr Section'), findsOneWidget);
    });
  });
}
