import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('ComponentVariantsSectionWidgetTest', () {
    Widget buildSectionHarness({
      required Size viewportSize,
      InMemoryKeyValueStore? store,
      Locale locale = const Locale('en'),
      Widget child = const SingleChildScrollView(
        child: ComponentVariantsSectionWidget(),
      ),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return ProviderScope(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(
            store ?? InMemoryKeyValueStore(),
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
            home: Scaffold(body: GlassAmbientBackdropWidget(child: child)),
          ),
        ),
      );
    }

    // Context: User selects Spotlight Backdrop in Settings -> UI Components.
    // Expected result: Live preview hot-swaps to SpotlightBackdropCarouselWidget and persists the selection in LocalKeyValueStore.
    testWidgets('selectVariant_spotlightBackdrop_hotSwapsPreviewAndPersists', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final InMemoryKeyValueStore store = InMemoryKeyValueStore();

      await tester.pumpWidget(
        buildSectionHarness(viewportSize: const Size(1200, 900), store: store),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ClassicPosterRailCarouselWidget), findsOneWidget);
      expect(find.byType(SpotlightBackdropCarouselWidget), findsNothing);

      await tester.tap(
        find.byKey(
          const ValueKey<String>(
            'component_variant_option_${ComponentVariantIds.carouselSpotlightBackdrop}',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SpotlightBackdropCarouselWidget), findsOneWidget);
      expect(find.byType(ClassicPosterRailCarouselWidget), findsNothing);

      final String? persistedJson = await store.readString(
        OpenfinStorageKeys.componentVariants,
      );
      expect(
        persistedJson,
        contains(ComponentVariantIds.carouselSpotlightBackdrop),
      );
    });

    // Context: Slot starts on its default variant, switches to a custom variant, and then taps Reset to Default.
    // Expected result: Reset button is disabled while default is active, enables on custom selection, and restores Classic Poster Rail on tap.
    testWidgets(
      'resetSlot_defaultAndCustomStates_togglesButtonAndRestoresDefault',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildSectionHarness(viewportSize: const Size(1200, 900)),
        );
        await tester.pumpAndSettle();

        final Finder resetButtonFinder = find.byKey(
          const ValueKey<String>(
            'component_slot_reset_${ComponentSlotIds.mediaCarousel}',
          ),
        );
        expect(
          tester.widget<GlassActionButtonWidget>(resetButtonFinder).onPressed,
          isNull,
        );

        await tester.tap(
          find.byKey(
            const ValueKey<String>(
              'component_variant_option_${ComponentVariantIds.carouselSpotlightBackdrop}',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<GlassActionButtonWidget>(resetButtonFinder).onPressed,
          isNotNull,
        );

        await tester.tap(resetButtonFinder);
        await tester.pumpAndSettle();

        expect(find.byType(ClassicPosterRailCarouselWidget), findsOneWidget);
        expect(
          tester.widget<GlassActionButtonWidget>(resetButtonFinder).onPressed,
          isNull,
        );
      },
    );

    // Context: User interacts with the live preview segmented control (Populated, Loading, Empty) and taps a sample item.
    // Expected result: Tapping a sample item displays feedback banner; Loading renders skeletons; Empty renders GlassEmptyStateWidget.
    testWidgets(
      'previewControls_modeSwitchAndItemTap_updatesPreviewAndShowsFeedback',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildSectionHarness(viewportSize: const Size(1200, 900)),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FullBleedMediaPosterCardWidget), findsWidgets);
        await tester.ensureVisible(find.text('Solaris Horizon'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Solaris Horizon'));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('media_carousel_preview_feedback')),
          findsOneWidget,
        );
        expect(find.textContaining('Solaris Horizon'), findsWidgets);

        await tester.ensureVisible(find.text('Loading'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Loading'));
        // FullBleedMediaPosterSkeletonCardWidget runs a repeating shimmer
        // animation, so pump a bounded frame instead of pumpAndSettle.
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.byType(FullBleedMediaPosterSkeletonCardWidget),
          findsWidgets,
        );

        await tester.ensureVisible(find.text('Empty'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.text('Empty'));
        await tester.pumpAndSettle();
        expect(find.byType(GlassEmptyStateWidget), findsOneWidget);
      },
    );

    // Context: Spotlight Backdrop is selected, then its capability flag is toggled OFF and back ON live.
    // Expected result: Turning flag OFF hides Spotlight option and falls back to Classic Poster Rail; turning ON restores Spotlight Backdrop automatically.
    testWidgets(
      'toggleSpotlightFlag_offAndBackOn_fallsBackAndRestoresSelection',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildSectionHarness(viewportSize: const Size(1200, 900)),
        );
        await tester.pumpAndSettle();

        final Finder spotlightOptionFinder = find.byKey(
          const ValueKey<String>(
            'component_variant_option_${ComponentVariantIds.carouselSpotlightBackdrop}',
          ),
        );
        await tester.tap(spotlightOptionFinder);
        await tester.pumpAndSettle();
        expect(find.byType(SpotlightBackdropCarouselWidget), findsOneWidget);

        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(ComponentVariantsSectionWidget)),
        );
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.componentCarouselSpotlightBackdrop,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        expect(spotlightOptionFinder, findsNothing);
        expect(find.byType(ClassicPosterRailCarouselWidget), findsOneWidget);

        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.componentCarouselSpotlightBackdrop,
              isEnabled: true,
            );
        await tester.pumpAndSettle();

        expect(spotlightOptionFinder, findsOneWidget);
        expect(find.byType(SpotlightBackdropCarouselWidget), findsOneWidget);
      },
    );

    // Context: SettingsModulePage displays the UI Components category and the master settings.section.component_variants flag is toggled OFF live.
    // Expected result: ComponentVariantsSectionWidget is hidden cleanly and the empty state with Modules shortcut is shown.
    testWidgets('toggleMasterFlag_disabled_hidesSectionAndShowsEmptyState', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildSectionHarness(
          viewportSize: const Size(1200, 900),
          child: const SettingsModulePage(
            requestedLocaleTag: 'en',
            initialCategoryId: OpenfinSettingsCategoryIds.components,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ComponentVariantsSectionWidget), findsOneWidget);

      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(SettingsModulePage)),
      );
      await container
          .read(featureFlagsProvider.notifier)
          .setFlag(
            flagId: FeatureFlagIds.settingsSectionComponentVariants,
            isEnabled: false,
          );
      await tester.pumpAndSettle();

      expect(find.byType(ComponentVariantsSectionWidget), findsNothing);
      expect(find.byType(GlassEmptyStateWidget), findsOneWidget);
      expect(find.text('Open Modules & Flags'), findsOneWidget);
    });

    // Context: ComponentVariantsSectionWidget renders on a compact portrait viewport (390x844) and on a landscape split viewport (1200x800).
    // Expected result: Stacks selector above preview vertically (preview.dy > selector.dy, aligned dx) on BOTH compact portrait and landscape split viewports with zero overflow exceptions.
    testWidgets(
      'build_compactAndLandscapeViewports_adaptsLayoutWithoutOverflow',
      (WidgetTester tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(
          buildSectionHarness(viewportSize: const Size(390, 844)),
        );
        await tester.pumpAndSettle();

        final Finder selectorCardFinder = find.byKey(
          const ValueKey<String>(
            'component_slot_card_${ComponentSlotIds.mediaCarousel}',
          ),
        );
        final Finder previewCardFinder = find.byKey(
          const ValueKey<String>('media_carousel_live_preview_card'),
        );

        final Offset compactSelectorTopLeft = tester.getTopLeft(
          selectorCardFinder,
        );
        final Offset compactPreviewTopLeft = tester.getTopLeft(
          previewCardFinder,
        );
        expect(
          compactPreviewTopLeft.dy,
          greaterThan(compactSelectorTopLeft.dy),
        );
        expect(
          compactPreviewTopLeft.dx,
          closeTo(compactSelectorTopLeft.dx, 0.5),
        );
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(1200, 800);
        await tester.pumpWidget(
          buildSectionHarness(viewportSize: const Size(1200, 800)),
        );
        await tester.pumpAndSettle();

        final Offset splitSelectorTopLeft = tester.getTopLeft(
          selectorCardFinder,
        );
        final Offset splitPreviewTopLeft = tester.getTopLeft(previewCardFinder);
        expect(splitPreviewTopLeft.dy, greaterThan(splitSelectorTopLeft.dy));
        expect(splitPreviewTopLeft.dx, closeTo(splitSelectorTopLeft.dx, 0.5));
        expect(tester.takeException(), isNull);
      },
    );

    // Context: ComponentVariantsSectionWidget renders under the French locale (fr).
    // Expected result: Displays translated French headings, variant labels, reset button, and live preview copy.
    testWidgets('build_frenchLocale_rendersTranslatedCopy', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildSectionHarness(
          viewportSize: const Size(1200, 900),
          locale: const Locale('fr'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Composants UI'), findsOneWidget);
      expect(find.text('Carrousel multimédia'), findsOneWidget);
      expect(find.text("Rail d'affiches classique"), findsWidgets);
      expect(find.text('Carrousel Vedette'), findsOneWidget);
      expect(find.text('Aperçu interactif en direct'), findsOneWidget);
      expect(find.text('Rétablir par défaut'), findsWidgets);
    });
  });
}
