import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../showcase/showcase_catalog_resolver.dart';
import '../../showcase/showcase_destination_id.dart';
import '../../showcase/showcase_settings_category_id.dart';
import '../state/showcase_shell_state.dart';

/// Riverpod provider exposing reactive [ShowcaseShellState] and navigation /
/// preview commands via [ShowcaseShellNotifier].
final NotifierProvider<ShowcaseShellNotifier, ShowcaseShellState>
showcaseShellProvider =
    NotifierProvider<ShowcaseShellNotifier, ShowcaseShellState>(
      ShowcaseShellNotifier.new,
    );

/// Riverpod notifier orchestrating 4-tab Floating Glass Dock navigation,
/// per-tab Master-Detail selection, active-tab compact Back popping, adaptive
/// viewport resize transitions, and offline preview interactions.
final class ShowcaseShellNotifier extends Notifier<ShowcaseShellState> {
  @override
  ShowcaseShellState build() {
    return ShowcaseShellState.initial();
  }

  /// Selects a Floating Glass Dock [destination].
  ///
  /// If the user taps the **already-active** destination while inside a
  /// `compact` Detail view, pops cleanly back to that destination's Master root
  /// view instead of performing a no-op.
  void selectDestination({
    required ShowcaseDestinationId destination,
    required OpenfinBreakpoint activeBreakpoint,
  }) {
    if (state.activeDestination == destination) {
      if (!activeBreakpoint.isSplitLayout &&
          state.isCompactDetailOpen(destination)) {
        closeCompactDetail(destination);
      }
      return;
    }

    final Map<ShowcaseDestinationId, String?> updatedSelectedItems =
        Map<ShowcaseDestinationId, String?>.of(state.selectedItemIds);

    // When switching into a media tab on a split (`medium`/`expanded`) layout
    // without an explicit prior selection, auto-select its first curated item
    // so the right-hand Detail pane is immediately populated and meaningful.
    if (activeBreakpoint.isSplitLayout &&
        destination != ShowcaseDestinationId.settings &&
        updatedSelectedItems[destination] == null) {
      updatedSelectedItems[destination] =
          ShowcaseCatalogResolver.defaultItemIdForDestination(destination);
    }

    state = state.copyWith(
      activeDestination: destination,
      selectedItemIds: updatedSelectedItems,
      clearPlaybackPreviewNotice: true,
    );
  }

  /// Selects a curated media item [itemId] inside [destination] and opens its
  /// Detail view on `compact` viewports.
  void selectMediaItem({
    required ShowcaseDestinationId destination,
    required String itemId,
    required bool openCompactDetail,
  }) {
    final Map<ShowcaseDestinationId, String?> updatedSelectedItems =
        Map<ShowcaseDestinationId, String?>.of(state.selectedItemIds)
          ..[destination] = itemId;

    final Map<ShowcaseDestinationId, bool> updatedCompactOpenMap =
        Map<ShowcaseDestinationId, bool>.of(state.compactDetailOpenByTab);
    if (openCompactDetail) {
      updatedCompactOpenMap[destination] = true;
    }

    state = state.copyWith(
      selectedItemIds: updatedSelectedItems,
      compactDetailOpenByTab: updatedCompactOpenMap,
      clearPlaybackPreviewNotice: true,
    );
  }

  /// Selects a Settings Master [category] and opens its Detail pane on
  /// `compact` viewports.
  void selectSettingsCategory({
    required ShowcaseSettingsCategoryId category,
    required bool openCompactDetail,
  }) {
    final Map<ShowcaseDestinationId, bool> updatedCompactOpenMap =
        Map<ShowcaseDestinationId, bool>.of(state.compactDetailOpenByTab);
    if (openCompactDetail) {
      updatedCompactOpenMap[ShowcaseDestinationId.settings] = true;
    }

    state = state.copyWith(
      selectedSettingsCategory: category,
      compactDetailOpenByTab: updatedCompactOpenMap,
    );
  }

  /// Closes the compact Detail view for [destination], revealing the preserved
  /// Master list beneath it.
  void closeCompactDetail(ShowcaseDestinationId destination) {
    final Map<ShowcaseDestinationId, bool> updatedCompactOpenMap =
        Map<ShowcaseDestinationId, bool>.of(state.compactDetailOpenByTab)
          ..[destination] = false;

    state = state.copyWith(
      compactDetailOpenByTab: updatedCompactOpenMap,
      clearPlaybackPreviewNotice: true,
    );
  }

  /// Synchronizes Master-Detail state whenever the viewport crosses between
  /// `compact` and `medium` / `expanded` breakpoints (for example, rotating a
  /// tablet or resizing a foldable window).
  ///
  /// - **`compact` -> split (`medium`/`expanded`)**: preserves any already
  ///   selected item in the Detail pane, or auto-selects the first curated item
  ///   of the active media tab if none was selected yet.
  /// - **split (`medium`/`expanded`) -> `compact`**: preserves the active tab
  ///   and highlighted item while clearing compact detail overlays so the user
  ///   lands cleanly on the Master list and is never trapped on an unexpected
  ///   screen.
  void handleBreakpointTransition({
    required OpenfinBreakpoint previousBreakpoint,
    required OpenfinBreakpoint nextBreakpoint,
  }) {
    final bool wasSplitLayout = previousBreakpoint.isSplitLayout;
    final bool isNowSplitLayout = nextBreakpoint.isSplitLayout;

    if (!wasSplitLayout && isNowSplitLayout) {
      final ShowcaseDestinationId activeTab = state.activeDestination;
      if (activeTab != ShowcaseDestinationId.settings &&
          state.selectedItemIdFor(activeTab) == null) {
        final Map<ShowcaseDestinationId, String?> updatedSelectedItems =
            Map<ShowcaseDestinationId, String?>.of(state.selectedItemIds)
              ..[activeTab] =
                  ShowcaseCatalogResolver.defaultItemIdForDestination(
                    activeTab,
                  );
        state = state.copyWith(selectedItemIds: updatedSelectedItems);
      }
      return;
    }

    if (wasSplitLayout && !isNowSplitLayout) {
      state = state.copyWith(
        compactDetailOpenByTab: const <ShowcaseDestinationId, bool>{
          ShowcaseDestinationId.catalogue: false,
          ShowcaseDestinationId.movies: false,
          ShowcaseDestinationId.series: false,
          ShowcaseDestinationId.settings: false,
        },
      );
    }
  }

  /// Ensures the active media tab has a default item selected when first
  /// mounted directly on a `medium` or `expanded` split viewport.
  void ensureDefaultSelectionForSplitViewport(OpenfinBreakpoint breakpoint) {
    if (!breakpoint.isSplitLayout) {
      return;
    }
    final ShowcaseDestinationId activeTab = state.activeDestination;
    if (activeTab == ShowcaseDestinationId.settings ||
        state.selectedItemIdFor(activeTab) != null) {
      return;
    }
    final Map<ShowcaseDestinationId, String?> updatedSelectedItems =
        Map<ShowcaseDestinationId, String?>.of(state.selectedItemIds)
          ..[activeTab] = ShowcaseCatalogResolver.defaultItemIdForDestination(
            activeTab,
          );
    state = state.copyWith(selectedItemIds: updatedSelectedItems);
  }

  /// Toggles the local offline preview request state for a Catalogue [itemId].
  void toggleCatalogueRequestPreview(String itemId) {
    final Set<String> updatedRequestedIds = Set<String>.of(
      state.requestedCatalogueItemIds,
    );
    if (!updatedRequestedIds.add(itemId)) {
      updatedRequestedIds.remove(itemId);
    }
    state = state.copyWith(requestedCatalogueItemIds: updatedRequestedIds);
  }

  /// Triggers a non-destructive localized playback preview notice for
  /// [mediaTitle].
  void triggerPlaybackPreview(String mediaTitle) {
    state = state.copyWith(playbackPreviewMediaTitle: mediaTitle);
  }

  /// Dismisses the active non-destructive playback preview notice.
  void dismissPlaybackPreview() {
    state = state.copyWith(clearPlaybackPreviewNotice: true);
  }
}
