import 'package:feature_settings/feature_settings.dart';
import 'package:feature_settings/src/presentation/widgets/components/settings_components_detail_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('SettingsComponentsDetailViewTest', () {
    Widget createHarness({
      required ProviderContainer container,
      ValueChanged<String>? onNavigateToCategory,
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
            home: Scaffold(
              body: GlassAmbientBackdropWidget(
                child: SettingsComponentsDetailView(
                  onNavigateToCategory: onNavigateToCategory ?? (String _) {},
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Context: settings.section.component_variants is enabled with empty and then populated Catalogue/Library component slots.
    // Expected result: Renders all four tabs (General, Catalogue, Library, Media Detail); Catalogue and Library display localized empty states when unpopulated and render injected slot entries when populated.
    testWidgets(
      'build_enabledFlag_rendersFourTabsAndEmptyCatalogueLibraryStates',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer emptyContainer = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(emptyContainer.dispose);

        await tester.pumpWidget(createHarness(container: emptyContainer));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_general')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('settings_components_tab_catalogue'),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_library')),
          findsOneWidget,
        );
        expect(
          find.byKey(
            const ValueKey<String>('settings_components_tab_media_detail'),
          ),
          findsOneWidget,
        );
        expect(find.text('General'), findsOneWidget);

        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_components_tab_catalogue'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No Catalogue Components Yet'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_components_tab_library')),
        );
        await tester.pumpAndSettle();
        expect(find.text('No Library Components Yet'), findsOneWidget);

        final ProviderContainer populatedContainer = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
            settingsSlotEntriesProvider(
              UiSlotIds.settingsComponentsCatalogue,
            ).overrideWithValue(<GlassSlotEntry>[
              GlassSlotEntry(
                id: 'catalogue_card_density',
                title: 'Catalogue Card Density',
                priority: 10,
                builder: (BuildContext context) =>
                    const Text('Injected Catalogue Component Control'),
              ),
            ]),
            settingsSlotEntriesProvider(
              UiSlotIds.settingsComponentsLibrary,
            ).overrideWithValue(<GlassSlotEntry>[
              GlassSlotEntry(
                id: 'library_grid_density',
                title: 'Library Grid Density',
                priority: 10,
                builder: (BuildContext context) =>
                    const Text('Injected Library Component Control'),
              ),
            ]),
          ],
        );
        addTearDown(populatedContainer.dispose);

        await tester.pumpWidget(createHarness(container: populatedContainer));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_components_tab_catalogue'),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Injected Catalogue Component Control'),
          findsOneWidget,
        );
        expect(find.text('No Catalogue Components Yet'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey<String>('settings_components_tab_library')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Injected Library Component Control'), findsOneWidget);
        expect(find.text('No Library Components Yet'), findsNothing);
      },
    );

    // Context: User opens the Media Detail tab and toggles Audio Languages OFF while keeping Subtitle Languages ON, then reverses both switches.
    // Expected result: Audio Languages and Subtitle Languages update mediaDetailPreferencesProvider and persist in LocalKeyValueStore strictly independently.
    testWidgets(
      'toggleMediaDetailPills_audioAndSubtitleLanguages_updateIndependentlyAndPersist',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore sharedStore = InMemoryKeyValueStore();
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(sharedStore),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_components_tab_media_detail'),
          ),
        );
        await tester.pumpAndSettle();

        final Finder audioSwitchFinder = find.descendant(
          of: find.byKey(
            const ValueKey<String>('media_detail_pill_audio_languages'),
          ),
          matching: find.byType(Switch),
        );
        final Finder subtitleSwitchFinder = find.descendant(
          of: find.byKey(
            const ValueKey<String>('media_detail_pill_subtitle_languages'),
          ),
          matching: find.byType(Switch),
        );

        await tester.scrollUntilVisible(
          audioSwitchFinder,
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(audioSwitchFinder);
        await tester.pumpAndSettle();
        await tester.tap(audioSwitchFinder);
        await tester.pumpAndSettle();

        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showAudioLanguages,
          isFalse,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showSubtitleLanguages,
          isTrue,
        );

        // Verify persistence across a fresh service instance backed by sharedStore.
        final PersistentMediaDetailPreferencesService persistenceCheckService =
            PersistentMediaDetailPreferencesService(keyValueStore: sharedStore);
        final ObjectResult<MediaDetailDisplayPreferences> storedAfterAudioOff =
            await persistenceCheckService.getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );
        expect(storedAfterAudioOff.data?.showAudioLanguages, isFalse);
        expect(storedAfterAudioOff.data?.showSubtitleLanguages, isTrue);

        // Re-enable Audio Languages and disable Subtitle Languages independently.
        await tester.tap(audioSwitchFinder);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          subtitleSwitchFinder,
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(subtitleSwitchFinder);
        await tester.pumpAndSettle();
        await tester.tap(subtitleSwitchFinder);
        await tester.pumpAndSettle();

        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showAudioLanguages,
          isTrue,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showSubtitleLanguages,
          isFalse,
        );

        final PersistentMediaDetailPreferencesService secondPersistenceCheck =
            PersistentMediaDetailPreferencesService(keyValueStore: sharedStore);
        final ObjectResult<MediaDetailDisplayPreferences>
        storedAfterSubtitleOff = await secondPersistenceCheck
            .getMediaDetailPreferences(
              const GetMediaDetailPreferencesRequest(),
            );
        expect(storedAfterSubtitleOff.data?.showAudioLanguages, isTrue);
        expect(storedAfterSubtitleOff.data?.showSubtitleLanguages, isFalse);
      },
    );

    // Context: Both media.carousel variant and Media Detail pills are modified, and the user cancels then confirms the General tab Reset to Defaults dialog.
    // Expected result: Cancelling keeps all modifications; confirming resets only media.carousel back to default while Media Detail pills stay modified.
    testWidgets(
      'resetGeneralTab_confirmDialog_resetsOnlyMediaCarouselAndPreservesMediaDetail',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        // Modify both media.carousel variant and a Media Detail pill.
        await container
            .read(componentVariantPreferencesProvider.notifier)
            .selectVariant(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            );
        await container
            .read(mediaDetailPreferencesProvider.notifier)
            .updatePreferences(
              const UpdateMediaDetailPreferencesRequest(
                showReleaseYear: false,
                showAudioLanguages: false,
              ),
            );
        await tester.pumpAndSettle();

        final Finder generalResetButton = find.byKey(
          const ValueKey<String>('components_general_reset_button'),
        );
        await tester.scrollUntilVisible(
          generalResetButton,
          300,
          scrollable: find
              .byWidgetPredicate(
                (Widget widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.ensureVisible(generalResetButton);
        await tester.pumpAndSettle();
        await tester.tap(generalResetButton);
        await tester.pumpAndSettle();

        // Cancel dialog: all changes must remain untouched.
        expect(find.text('Reset General Components?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Cancel'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          container
              .read(
                resolvedComponentVariantProvider(
                  ComponentSlotIds.mediaCarousel,
                ),
              )
              .variantId,
          ComponentVariantIds.carouselSpotlightBackdrop,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showReleaseYear,
          isFalse,
        );

        // Open dialog again and confirm: only media.carousel resets.
        await tester.tap(generalResetButton);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Reset'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          container
              .read(
                resolvedComponentVariantProvider(
                  ComponentSlotIds.mediaCarousel,
                ),
              )
              .variantId,
          ComponentVariantIds.carouselClassicPosterRail,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showReleaseYear,
          isFalse,
        );
        expect(
          container
              .read(mediaDetailPreferencesProvider)
              .preferences
              .showAudioLanguages,
          isFalse,
        );
      },
    );

    // Context: Media Detail pills and media.detail variant are modified while media.carousel is set to Spotlight Backdrop, and the user cancels then confirms the Media Detail Reset dialog.
    // Expected result: Cancelling preserves all changes; confirming resets all 10 pills to ON and media.detail back to default while leaving media.carousel as Spotlight Backdrop.
    testWidgets(
      'resetMediaDetailTab_confirmDialog_resetsAllTenPillsAndMediaDetailVariantOnly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const String alternateDetailVariantId = 'detail.cinematic_test_variant';
        final ComponentRegistry customRegistry =
            DefaultComponentCatalog.buildRegistry(
              additionalVariants: const <ComponentVariantDescriptor>[
                ComponentVariantDescriptor(
                  variantId: alternateDetailVariantId,
                  slotId: ComponentSlotIds.mediaDetail,
                  titleKey: 'componentVariantDetailStandardPosterTitle',
                  descriptionKey:
                      'componentVariantDetailStandardPosterDescription',
                  aspectRatioLabelKey:
                      'componentVariantDetailStandardPosterRatioBadge',
                  isDefault: false,
                  displayOrder: 20,
                ),
              ],
            );

        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
            componentRegistryProvider.overrideWithValue(customRegistry),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(createHarness(container: container));
        await tester.pumpAndSettle();

        // Modify media.carousel, media.detail, and all 10 Media Detail pills.
        await container
            .read(componentVariantPreferencesProvider.notifier)
            .selectVariant(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            );
        await container
            .read(componentVariantPreferencesProvider.notifier)
            .selectVariant(
              slotId: ComponentSlotIds.mediaDetail,
              variantId: alternateDetailVariantId,
            );
        await container
            .read(mediaDetailPreferencesProvider.notifier)
            .updatePreferences(
              const UpdateMediaDetailPreferencesRequest(
                showReleaseYear: false,
                showRuntimeOrSeasons: false,
                showRating: false,
                showContentRating: false,
                showStatus: false,
                showGenres: false,
                showVideoQuality: false,
                showAudioQuality: false,
                showAudioLanguages: false,
                showSubtitleLanguages: false,
              ),
            );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(
            const ValueKey<String>('settings_components_tab_media_detail'),
          ),
        );
        await tester.pumpAndSettle();

        final Finder mediaDetailResetButton = find.byKey(
          const ValueKey<String>('components_media_detail_reset_button'),
        );
        await tester.scrollUntilVisible(
          mediaDetailResetButton,
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(mediaDetailResetButton);
        await tester.pumpAndSettle();
        await tester.tap(mediaDetailResetButton);
        await tester.pumpAndSettle();

        // Cancel dialog: all changes must remain untouched.
        expect(find.text('Reset Media Detail Settings?'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Cancel'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          container.read(mediaDetailPreferencesProvider).preferences,
          isNot(MediaDetailDisplayPreferences.defaults),
        );
        expect(
          container
              .read(
                resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail),
              )
              .variantId,
          alternateDetailVariantId,
        );

        // Open dialog again and confirm: all 10 pills and media.detail reset, media.carousel stays Spotlight Backdrop.
        await tester.tap(mediaDetailResetButton);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.text('Reset'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          container.read(mediaDetailPreferencesProvider).preferences,
          MediaDetailDisplayPreferences.defaults,
        );
        expect(
          container
              .read(
                resolvedComponentVariantProvider(ComponentSlotIds.mediaDetail),
              )
              .variantId,
          ComponentVariantIds.detailStandardPoster,
        );
        expect(
          container
              .read(
                resolvedComponentVariantProvider(
                  ComponentSlotIds.mediaCarousel,
                ),
              )
              .variantId,
          ComponentVariantIds.carouselSpotlightBackdrop,
        );
      },
    );

    // Context: Feature flag settings.section.component_variants is toggled OFF and then back ON live with no external settings.components entries.
    // Expected result: Disabling hides the 4-tab view and shows the empty state with a CTA navigating to Modules & Feature Flags; re-enabling restores the 4-tab view.
    testWidgets(
      'disableComponentVariantsFlag_noExternalEntries_hidesTabsAndShowsEmptyStateWithCta',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<String> navigatedCategories = <String>[];
        final ProviderContainer container = ProviderContainer(
          overrides: [
            localKeyValueStoreProvider.overrideWithValue(
              InMemoryKeyValueStore(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createHarness(
            container: container,
            onNavigateToCategory: navigatedCategories.add,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_bar')),
          findsOneWidget,
        );

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.settingsSectionComponentVariants,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_bar')),
          findsNothing,
        );
        expect(find.text('No UI Component Extensions Yet'), findsOneWidget);
        expect(find.text('Open Modules & Flags'), findsOneWidget);

        await tester.tap(find.text('Open Modules & Flags'));
        await tester.pumpAndSettle();
        expect(navigatedCategories, <String>[
          OpenfinSettingsCategoryIds.modules,
        ]);

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.settingsSectionComponentVariants,
              isEnabled: true,
            );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('settings_components_tab_bar')),
          findsOneWidget,
        );
        expect(find.text('No UI Component Extensions Yet'), findsNothing);
      },
    );

    // Context: An external entry registered in UiSlotIds.settingsComponentsCatalogue throws during build.
    // Expected result: ModuleErrorBoundaryWidget isolates the failure into its fallback card without crashing the view or sibling tabs.
    testWidgets('build_throwingExternalSlotEntry_isolatedByErrorBoundary', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(InMemoryKeyValueStore()),
          settingsSlotEntriesProvider(
            UiSlotIds.settingsComponentsCatalogue,
          ).overrideWithValue(<GlassSlotEntry>[
            GlassSlotEntry(
              id: 'faulty_catalogue_component',
              title: 'Faulty Catalogue Component',
              priority: 10,
              builder: (BuildContext context) {
                throw StateError('Simulated Catalogue slot crash');
              },
            ),
          ]),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(createHarness(container: container));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('settings_components_tab_catalogue')),
      );
      await tester.pumpAndSettle();

      // ModuleErrorBoundaryWidget catches the build error, reports it via
      // FlutterError.reportError, and renders its isolated fallback card.
      expect(tester.takeException(), isA<StateError>());
      expect(
        find.byKey(
          const ValueKey<String>(
            'module_error_fallback_faulty_catalogue_component',
          ),
        ),
        findsOneWidget,
      );
      expect(find.text('Section unavailable'), findsOneWidget);

      // Sibling tabs remain completely functional.
      await tester.tap(
        find.byKey(const ValueKey<String>('settings_components_tab_library')),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('No Library Components Yet'), findsOneWidget);
    });
  });
}
