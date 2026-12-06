import 'package:flutter/foundation.dart';

import '../../showcase/showcase_catalog_resolver.dart';
import '../../showcase/showcase_destination_id.dart';
import '../../showcase/showcase_settings_category_id.dart';

/// Immutable UI state driving `OpenfinShowcaseShellPage`, its 4 preview
/// destinations, per-tab Master-Detail selections, compact Detail navigation,
/// local preview request overrides, and non-destructive playback preview
/// notices.
@immutable
final class ShowcaseShellState {
  /// Creates a [ShowcaseShellState].
  const ShowcaseShellState({
    required this.activeDestination,
    required this.selectedItemIds,
    required this.compactDetailOpenByTab,
    required this.selectedSettingsCategory,
    required this.requestedCatalogueItemIds,
    this.playbackPreviewMediaTitle,
  });

  /// Default initial shell state starting on `Catalogue` with no compact
  /// Detail overlay open yet.
  factory ShowcaseShellState.initial() {
    return ShowcaseShellState(
      activeDestination: ShowcaseDestinationId.catalogue,
      selectedItemIds: Map<ShowcaseDestinationId, String?>.unmodifiable(
        const <ShowcaseDestinationId, String?>{},
      ),
      compactDetailOpenByTab: Map<ShowcaseDestinationId, bool>.unmodifiable(
        const <ShowcaseDestinationId, bool>{
          ShowcaseDestinationId.catalogue: false,
          ShowcaseDestinationId.movies: false,
          ShowcaseDestinationId.series: false,
          ShowcaseDestinationId.settings: false,
        },
      ),
      selectedSettingsCategory: ShowcaseSettingsCategoryId.appearance,
      requestedCatalogueItemIds: Set<String>.unmodifiable(const <String>{
        ShowcaseCatalogResolver.defaultRequestedCatalogueItemId,
      }),
    );
  }

  /// Currently selected Floating Glass Dock destination.
  final ShowcaseDestinationId activeDestination;

  /// Explicitly selected curated media item ID per media tab (`null` when not
  /// yet selected on `compact`).
  final Map<ShowcaseDestinationId, String?> selectedItemIds;

  /// Tracks whether each destination currently has its `compact` Detail screen
  /// open above the Master list.
  final Map<ShowcaseDestinationId, bool> compactDetailOpenByTab;

  /// Active Settings category displayed in the Settings Detail pane.
  final ShowcaseSettingsCategoryId selectedSettingsCategory;

  /// Set of Catalogue showcase item IDs currently marked as locally requested
  /// in the offline Seerr preview.
  final Set<String> requestedCatalogueItemIds;

  /// Optional title of the media/episode currently displayed inside the
  /// non-destructive playback preview notice banner.
  final String? playbackPreviewMediaTitle;

  /// Returns `true` when [destination] currently has a compact Detail overlay
  /// open.
  bool isCompactDetailOpen(ShowcaseDestinationId destination) {
    return compactDetailOpenByTab[destination] ?? false;
  }

  /// Returns the explicitly selected item ID for [destination], if any.
  String? selectedItemIdFor(ShowcaseDestinationId destination) {
    return selectedItemIds[destination];
  }

  /// Returns `true` when [itemId] is currently marked as requested in the
  /// offline Catalogue preview.
  bool isCatalogueItemRequested(String itemId) {
    return requestedCatalogueItemIds.contains(itemId);
  }

  /// Returns a copy with any supplied fields replaced.
  ShowcaseShellState copyWith({
    ShowcaseDestinationId? activeDestination,
    Map<ShowcaseDestinationId, String?>? selectedItemIds,
    Map<ShowcaseDestinationId, bool>? compactDetailOpenByTab,
    ShowcaseSettingsCategoryId? selectedSettingsCategory,
    Set<String>? requestedCatalogueItemIds,
    String? playbackPreviewMediaTitle,
    bool clearPlaybackPreviewNotice = false,
  }) {
    return ShowcaseShellState(
      activeDestination: activeDestination ?? this.activeDestination,
      selectedItemIds: selectedItemIds != null
          ? Map<ShowcaseDestinationId, String?>.unmodifiable(selectedItemIds)
          : this.selectedItemIds,
      compactDetailOpenByTab: compactDetailOpenByTab != null
          ? Map<ShowcaseDestinationId, bool>.unmodifiable(
              compactDetailOpenByTab,
            )
          : this.compactDetailOpenByTab,
      selectedSettingsCategory:
          selectedSettingsCategory ?? this.selectedSettingsCategory,
      requestedCatalogueItemIds: requestedCatalogueItemIds != null
          ? Set<String>.unmodifiable(requestedCatalogueItemIds)
          : this.requestedCatalogueItemIds,
      playbackPreviewMediaTitle: clearPlaybackPreviewNotice
          ? null
          : (playbackPreviewMediaTitle ?? this.playbackPreviewMediaTitle),
    );
  }
}
