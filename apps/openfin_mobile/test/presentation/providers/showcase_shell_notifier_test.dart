import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/presentation/providers/showcase_shell_notifier.dart';
import 'package:openfin_mobile/src/presentation/state/showcase_shell_state.dart';
import 'package:openfin_mobile/src/showcase/showcase_catalog_resolver.dart';
import 'package:openfin_mobile/src/showcase/showcase_destination_id.dart';

void main() {
  group('ShowcaseShellNotifierTest', () {
    // Context: User selects distinct media items on Catalogue and Movies while switching back and forth between tabs.
    // Expected result: Active destination updates cleanly while preserving independent item selections per tab and auto-selecting defaults on split viewports.
    test('selectDestination_switchingTabs_preservesIndependentSelections', () {
      final ProviderContainer providerContainer = ProviderContainer();
      addTearDown(providerContainer.dispose);

      final ShowcaseShellNotifier shellNotifier = providerContainer.read(
        showcaseShellProvider.notifier,
      );

      shellNotifier.selectMediaItem(
        destination: ShowcaseDestinationId.catalogue,
        itemId: 'catalogue_starfall_protocol',
        openCompactDetail: true,
      );

      shellNotifier.selectDestination(
        destination: ShowcaseDestinationId.movies,
        activeBreakpoint: OpenfinBreakpoint.medium,
      );

      final ShowcaseShellState moviesState = providerContainer.read(
        showcaseShellProvider,
      );
      expect(moviesState.activeDestination, ShowcaseDestinationId.movies);
      expect(
        moviesState.selectedItemIdFor(ShowcaseDestinationId.movies),
        ShowcaseCatalogResolver.defaultMovieItemId,
      );
      expect(
        moviesState.selectedItemIdFor(ShowcaseDestinationId.catalogue),
        'catalogue_starfall_protocol',
      );

      shellNotifier.selectMediaItem(
        destination: ShowcaseDestinationId.movies,
        itemId: 'movie_velvet_noir',
        openCompactDetail: false,
      );

      shellNotifier.selectDestination(
        destination: ShowcaseDestinationId.catalogue,
        activeBreakpoint: OpenfinBreakpoint.compact,
      );

      final ShowcaseShellState restoredCatalogueState = providerContainer.read(
        showcaseShellProvider,
      );
      expect(
        restoredCatalogueState.activeDestination,
        ShowcaseDestinationId.catalogue,
      );
      expect(
        restoredCatalogueState.selectedItemIdFor(
          ShowcaseDestinationId.catalogue,
        ),
        'catalogue_starfall_protocol',
      );
      expect(
        restoredCatalogueState.selectedItemIdFor(ShowcaseDestinationId.movies),
        'movie_velvet_noir',
      );
    });

    // Context: User opens a compact Detail view on Catalogue and then taps the already-active Catalogue dock destination.
    // Expected result: Pops the compact Detail view back to Master while keeping the selected item ID intact.
    test(
      'selectDestination_tappingActiveTabWhileCompactDetailOpen_popsToMaster',
      () {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ShowcaseShellNotifier shellNotifier = providerContainer.read(
          showcaseShellProvider.notifier,
        );

        shellNotifier.selectMediaItem(
          destination: ShowcaseDestinationId.catalogue,
          itemId: 'catalogue_midnight_archive',
          openCompactDetail: true,
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCompactDetailOpen(ShowcaseDestinationId.catalogue),
          isTrue,
        );

        shellNotifier.selectDestination(
          destination: ShowcaseDestinationId.catalogue,
          activeBreakpoint: OpenfinBreakpoint.compact,
        );

        final ShowcaseShellState poppedState = providerContainer.read(
          showcaseShellProvider,
        );
        expect(
          poppedState.isCompactDetailOpen(ShowcaseDestinationId.catalogue),
          isFalse,
        );
        expect(
          poppedState.selectedItemIdFor(ShowcaseDestinationId.catalogue),
          'catalogue_midnight_archive',
        );
      },
    );

    // Context: Viewport transitions from compact to medium (auto-selecting when empty) and later shrinks from medium back to compact while compact detail flags were true.
    // Expected result: Expanding selects the default item when none is chosen; shrinking closes all compact detail overlays while preserving selected item IDs.
    test(
      'handleBreakpointTransition_expandAndShrink_syncsSelectionAndClosesCompactDetail',
      () {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ShowcaseShellNotifier shellNotifier = providerContainer.read(
          showcaseShellProvider.notifier,
        );

        shellNotifier.handleBreakpointTransition(
          previousBreakpoint: OpenfinBreakpoint.compact,
          nextBreakpoint: OpenfinBreakpoint.medium,
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .selectedItemIdFor(ShowcaseDestinationId.catalogue),
          ShowcaseCatalogResolver.defaultCatalogueItemId,
        );

        shellNotifier.selectMediaItem(
          destination: ShowcaseDestinationId.catalogue,
          itemId: 'catalogue_starfall_protocol',
          openCompactDetail: true,
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCompactDetailOpen(ShowcaseDestinationId.catalogue),
          isTrue,
        );

        shellNotifier.handleBreakpointTransition(
          previousBreakpoint: OpenfinBreakpoint.medium,
          nextBreakpoint: OpenfinBreakpoint.compact,
        );

        final ShowcaseShellState shrunkState = providerContainer.read(
          showcaseShellProvider,
        );
        expect(
          shrunkState.isCompactDetailOpen(ShowcaseDestinationId.catalogue),
          isFalse,
        );
        expect(
          shrunkState.selectedItemIdFor(ShowcaseDestinationId.catalogue),
          'catalogue_starfall_protocol',
        );
      },
    );

    // Context: User toggles local offline preview request state on an unrequested Catalogue item twice.
    // Expected result: First toggle marks the item as requested; second toggle removes it while keeping other requested items intact.
    test(
      'toggleCatalogueRequestPreview_toggledTwice_addsAndRemovesItemLocally',
      () {
        final ProviderContainer providerContainer = ProviderContainer();
        addTearDown(providerContainer.dispose);

        final ShowcaseShellNotifier shellNotifier = providerContainer.read(
          showcaseShellProvider.notifier,
        );

        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCatalogueItemRequested('catalogue_starfall_protocol'),
          isTrue,
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCatalogueItemRequested('catalogue_midnight_archive'),
          isFalse,
        );

        shellNotifier.toggleCatalogueRequestPreview(
          'catalogue_midnight_archive',
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCatalogueItemRequested('catalogue_midnight_archive'),
          isTrue,
        );

        shellNotifier.toggleCatalogueRequestPreview(
          'catalogue_midnight_archive',
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCatalogueItemRequested('catalogue_midnight_archive'),
          isFalse,
        );
        expect(
          providerContainer
              .read(showcaseShellProvider)
              .isCatalogueItemRequested('catalogue_starfall_protocol'),
          isTrue,
        );
      },
    );
  });
}
