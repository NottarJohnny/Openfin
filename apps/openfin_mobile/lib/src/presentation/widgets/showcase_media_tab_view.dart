import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_catalog_resolver.dart';
import '../../showcase/showcase_destination_id.dart';
import '../../showcase/showcase_media_item.dart';
import '../providers/showcase_shell_notifier.dart';
import '../state/showcase_shell_state.dart';
import 'showcase_media_detail_view.dart';
import 'showcase_media_master_list_widget.dart';

/// Hosts [AdaptiveMasterDetailScaffold] for one curated media showcase tab
/// (`Catalogue`, `Movies`, or `Series`).
final class ShowcaseMediaTabView extends ConsumerWidget {
  /// Creates a [ShowcaseMediaTabView].
  const ShowcaseMediaTabView({
    required this.destination,
    required this.title,
    required this.subtitle,
    super.key,
  });

  /// Showcase destination represented by this tab.
  final ShowcaseDestinationId destination;

  /// Localized tab heading.
  final String title;

  /// Localized tab subtitle.
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ShowcaseShellState shellState = ref.watch(showcaseShellProvider);
    final ShowcaseShellNotifier shellNotifier = ref.read(
      showcaseShellProvider.notifier,
    );
    final OpenfinBreakpoint activeBreakpoint = context.openfinBreakpoint;

    final List<ShowcaseMediaItem> mediaItems =
        ShowcaseCatalogResolver.resolveMediaItems(
          localizations: localizations,
          destination: destination,
        );

    final String? explicitSelectedId = shellState.selectedItemIdFor(
      destination,
    );
    // On split viewports (`medium`/`expanded`), default cleanly to the first
    // curated item whenever no explicit selection has been made yet.
    final String? effectiveSelectedId =
        explicitSelectedId ??
        (activeBreakpoint.isSplitLayout && mediaItems.isNotEmpty
            ? mediaItems.first.id
            : null);

    final ShowcaseMediaItem? selectedMediaItem = _findItemById(
      items: mediaItems,
      targetId: effectiveSelectedId,
    );
    final bool isCatalogueTab = destination == ShowcaseDestinationId.catalogue;

    return AdaptiveMasterDetailScaffold(
      isDetailOpenOnCompact: shellState.isCompactDetailOpen(destination),
      onCompactDetailClosed: () =>
          shellNotifier.closeCompactDetail(destination),
      compactBackLabel: localizations.compactDetailBackLabel,
      compactBackTooltip: localizations.compactDetailBackTooltip,
      compactDetailTitle: selectedMediaItem?.title,
      master: ShowcaseMediaMasterListWidget(
        title: title,
        subtitle: subtitle,
        items: mediaItems,
        selectedItemId: effectiveSelectedId,
        requestedItemIds: shellState.requestedCatalogueItemIds,
        isCatalogueTab: isCatalogueTab,
        onItemSelected: (ShowcaseMediaItem selectedItem) {
          shellNotifier.selectMediaItem(
            destination: destination,
            itemId: selectedItem.id,
            openCompactDetail: !activeBreakpoint.isSplitLayout,
          );
        },
      ),
      detail: selectedMediaItem == null
          ? null
          : ShowcaseMediaDetailView(
              mediaItem: selectedMediaItem,
              isCatalogueTab: isCatalogueTab,
              isCatalogueItemRequested: shellState.isCatalogueItemRequested(
                selectedMediaItem.id,
              ),
              playbackPreviewMediaTitle: shellState.playbackPreviewMediaTitle,
              onToggleCatalogueRequest: () => shellNotifier
                  .toggleCatalogueRequestPreview(selectedMediaItem.id),
              onTriggerPlaybackPreview: shellNotifier.triggerPlaybackPreview,
              onDismissPlaybackPreview: shellNotifier.dismissPlaybackPreview,
            ),
      emptyDetail: GlassEmptyStateWidget(
        icon: Icons.movie_filter_outlined,
        title: localizations.emptyDetailFallbackTitle,
        message: localizations.emptyDetailFallbackMessage,
      ),
    );
  }

  ShowcaseMediaItem? _findItemById({
    required List<ShowcaseMediaItem> items,
    required String? targetId,
  }) {
    if (targetId == null) {
      return null;
    }
    for (final ShowcaseMediaItem mediaItem in items) {
      if (mediaItem.id == targetId) {
        return mediaItem;
      }
    }
    return null;
  }
}
