import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_selected_item.dart';
import '../../../l10n/generated/feature_library_localizations.dart';
import '../../providers/library_slot_entries_provider.dart';
import 'library_movie_detail_section_widget.dart';
import 'library_series_detail_section_widget.dart';

/// Official injectable Detail container hosting `UiSlotIds.libraryDetail`.
///
/// Renders any externally registered [GlassSlotEntry] widgets for
/// `UiSlotIds.libraryDetail` inside a fault-isolated [GlassSlotHostWidget],
/// falling back cleanly to [LibraryMovieDetailSectionWidget] or
/// [LibrarySeriesDetailSectionWidget] (both built on
/// `LibraryDetailScaffoldWidget`) wrapped in [ModuleErrorBoundaryWidget] until
/// Issue #13 injects full Movie & Series Detail views.
final class LibraryDetailSlotContainerWidget extends ConsumerWidget {
  /// Creates a [LibraryDetailSlotContainerWidget].
  const LibraryDetailSlotContainerWidget({
    required this.selectedItem,
    super.key,
  });

  /// Currently selected Movie or TV Series item.
  final LibrarySelectedItem selectedItem;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    final List<GlassSlotEntry> injectedEntries = ref.watch(
      librarySlotEntriesProvider(UiSlotIds.libraryDetail),
    );

    if (injectedEntries.isNotEmpty) {
      return GlassSlotHostWidget(
        slotId: UiSlotIds.libraryDetail,
        entries: injectedEntries,
        errorFallbackTitle: l10n.libraryErrorTitle,
        errorFallbackMessage: l10n.libraryErrorUnexpected,
        errorRetryLabel: l10n.libraryRetryAction,
      );
    }

    return ModuleErrorBoundaryWidget(
      moduleId: UiSlotIds.libraryDetail,
      moduleName: selectedItem.title,
      fallbackTitle: l10n.libraryErrorTitle,
      fallbackMessage: l10n.libraryErrorUnexpected,
      retryLabel: l10n.libraryRetryAction,
      builder: (BuildContext boundaryContext) {
        return switch (selectedItem) {
          LibrarySelectedMovie(:final JellyfinMovieItem movie) =>
            LibraryMovieDetailSectionWidget(movie: movie),
          LibrarySelectedSeries(:final JellyfinSeriesItem series) =>
            LibrarySeriesDetailSectionWidget(series: series),
        };
      },
    );
  }
}
