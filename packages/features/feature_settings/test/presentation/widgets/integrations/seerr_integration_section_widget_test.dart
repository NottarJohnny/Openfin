import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../support/fake_seerr_connection_service.dart';

void main() {
  group('SeerrIntegrationSectionWidgetTest', () {
    const SeerrSessionCredentials sampleSeerrCredentials =
        SeerrSessionCredentials(
          serverUrl: 'https://seerr.example.com',
          authMode: SeerrAuthMode.jellyfin,
          userId: '42',
          username: 'alice',
          sessionCredential: 'connect.sid=s%3Astored-cookie',
        );

    Widget buildSettingsHarness({
      required InMemoryKeyValueStore keyValueStore,
      required EncryptedServerCredentialsVaultService vaultService,
      required FakeSeerrConnectionService connectionService,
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
          seerrConnectionServiceProvider.overrideWithValue(connectionService),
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
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: Feature flag settings.integration.seerr is toggled OFF and then back ON while Seerr credentials exist in the vault.
    // Expected result: Disabling hides the Seerr section immediately without clearing vault credentials; re-enabling restores the connected Seerr section.
    testWidgets('toggleFlagOffAndOn_hidesAndRestoresSectionWithoutClearingVault', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore keyValueStore = InMemoryKeyValueStore();
      final InMemorySecureKeyValueStore secureStore =
          InMemorySecureKeyValueStore();
      final EncryptedServerCredentialsVaultService vaultService =
          EncryptedServerCredentialsVaultService(
            secureKeyValueStore: secureStore,
          );
      await vaultService.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: sampleSeerrCredentials),
      );
      final FakeSeerrConnectionService connectionService =
          FakeSeerrConnectionService();

      await tester.pumpWidget(
        buildSettingsHarness(
          keyValueStore: keyValueStore,
          vaultService: vaultService,
          connectionService: connectionService,
        ),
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

      // Open Modules & Feature Flags -> Sections tab and toggle settings.integration.seerr OFF.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_modules')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
      );
      await tester.pumpAndSettle();

      final Finder seerrFlagSwitch = find.byKey(
        const ValueKey<String>(
          'feature_flag_switch_${FeatureFlagIds.settingsIntegrationSeerr}',
        ),
      );
      await tester.scrollUntilVisible(
        seerrFlagSwitch,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(seerrFlagSwitch);
      await tester.pumpAndSettle();

      // Switch back to Integrations: Seerr card must be hidden, vault untouched.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_integrations')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('seerr_integration_section_card')),
        findsNothing,
      );
      final ObjectResult<SeerrSessionCredentials?> vaultWhileOff =
          await vaultService.getSeerrCredentials(
            const GetSeerrCredentialsRequest(),
          );
      expect(vaultWhileOff.data, sampleSeerrCredentials);

      // Toggle settings.integration.seerr back ON and confirm card returns.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_modules')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_modules_tab_sections')),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        seerrFlagSwitch,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(seerrFlagSwitch);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings_category_integrations')),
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
      expect(find.text('Connected'), findsOneWidget);
    });

    // Context: User enters an explicit cleartext http:// URL in the Seerr form and taps Connect.
    // Expected result: Displays the localized HTTPS-required inline validation error without invoking SeerrConnectionService.authenticate.
    testWidgets(
      'connectFlow_explicitHttpUrl_showsInlineHttpsErrorWithoutNetworkCall',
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
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            connectionService: connectionService,
          ),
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

        final Finder serverUrlField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_server_url_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(serverUrlField);
        await tester.enterText(serverUrlField, 'http://seerr.example.com');

        final Finder identifierField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_identifier_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(identifierField);
        await tester.enterText(identifierField, 'alice');

        final Finder passwordField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_password_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(passwordField);
        await tester.enterText(passwordField, 'secret-password');

        final Finder submitButton = find.byKey(
          const ValueKey<String>('seerr_submit_button'),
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
        expect(connectionService.authenticateCalls, isEmpty);
      },
    );

    // Context: User enters valid Seerr credentials, submits Connect, sees the Connected summary, and then confirms Disconnect via the confirmation dialog.
    // Expected result: Transitions to Connected summary with server/user metadata, then resets to Unconfigured form and clears vault upon confirming Disconnect.
    testWidgets(
      'connectFlow_validCredentials_updatesToConnectedSummaryAndSupportsDisconnectConfirmation',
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
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            connectionService: connectionService,
          ),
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

        final Finder serverUrlField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_server_url_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(serverUrlField);
        await tester.enterText(serverUrlField, 'seerr.example.com');

        final Finder identifierField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_identifier_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(identifierField);
        await tester.enterText(identifierField, 'alice');

        final Finder passwordField = find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_password_field')),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(passwordField);
        await tester.enterText(passwordField, 'secret-password');

        final Finder submitButton = find.byKey(
          const ValueKey<String>('seerr_submit_button'),
        );
        await tester.ensureVisible(submitButton);
        await tester.tap(submitButton);
        await tester.pumpAndSettle();

        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('https://seerr.example.com'), findsOneWidget);
        expect(find.text('alice'), findsOneWidget);
        expect(find.text('2.5.0'), findsOneWidget);

        // Tap Disconnect and confirm in the GlassConfirmationDialogWidget.
        final Finder disconnectButton = find.byKey(
          const ValueKey<String>('seerr_disconnect_button'),
        );
        await tester.ensureVisible(disconnectButton);
        await tester.tap(disconnectButton);
        await tester.pumpAndSettle();

        expect(find.text('Disconnect Seerr?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Disconnect'),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unconfigured'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('seerr_submit_button')),
          findsOneWidget,
        );
        final ObjectResult<SeerrSessionCredentials?> vaultAfterDisconnect =
            await vaultService.getSeerrCredentials(
              const GetSeerrCredentialsRequest(),
            );
        expect(vaultAfterDisconnect.data, isNull);
      },
    );

    // Context: Persisted Seerr credentials fail startup validation with HTTP 401 (seerrSessionExpired).
    // Expected result: Renders Session Expired badge and banner, pre-fills server URL and username in the reconnect form, leaves password empty, and shows Reconnect button.
    testWidgets('sessionExpiredState_prefillsServerUrlAndUsernameForReconnect', (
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
      await vaultService.saveSeerrCredentials(
        const SaveSeerrCredentialsRequest(credentials: sampleSeerrCredentials),
      );
      final FakeSeerrConnectionService connectionService =
          FakeSeerrConnectionService(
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
        buildSettingsHarness(
          keyValueStore: keyValueStore,
          vaultService: vaultService,
          connectionService: connectionService,
        ),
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

      expect(find.text('Session Expired'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('seerr_session_expired_banner')),
        findsOneWidget,
      );
      expect(find.text('Reconnect'), findsOneWidget);

      final TextField serverUrlField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_server_url_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField identifierField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_identifier_field')),
          matching: find.byType(TextField),
        ),
      );
      final TextField passwordField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('seerr_password_field')),
          matching: find.byType(TextField),
        ),
      );

      expect(serverUrlField.controller?.text, 'https://seerr.example.com');
      expect(identifierField.controller?.text, 'alice');
      expect(passwordField.controller?.text, isEmpty);
    });

    // Context: SeerrIntegrationSectionWidget is rendered in English and then switched to French.
    // Expected result: All Seerr status badges, form labels, auth mode options, and submit buttons switch cleanly between EN and FR without hardcoded strings.
    testWidgets(
      'localeSwitch_enAndFr_updatesAllSeerrLabelsWithoutHardcodedText',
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
        final FakeSeerrConnectionService connectionService =
            FakeSeerrConnectionService();

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            connectionService: connectionService,
          ),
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

        final Finder seerrCard = find.byKey(
          const ValueKey<String>('seerr_integration_section_card'),
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Unconfigured')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Server URL')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: seerrCard,
            matching: find.text('Authentication Mode'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: seerrCard,
            matching: find.text('Jellyfin Account'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Local Account')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Connect')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          buildSettingsHarness(
            keyValueStore: keyValueStore,
            vaultService: vaultService,
            connectionService: connectionService,
            locale: const Locale('fr'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(of: seerrCard, matching: find.text('Non configuré')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('URL du serveur')),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: seerrCard,
            matching: find.text("Mode d'authentification"),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: seerrCard,
            matching: find.text('Compte Jellyfin'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Compte local')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Se connecter')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Unconfigured')),
          findsNothing,
        );
        expect(
          find.descendant(of: seerrCard, matching: find.text('Server URL')),
          findsNothing,
        );
      },
    );
  });
}
