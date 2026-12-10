import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';
import '../../providers/series_slot_entries_provider.dart';
import 'series_temporary_detail_preview_widget.dart';

/// Official injectable Detail container hosting `UiSlotIds.seriesDetail`.
///
/// Renders any externally registered [GlassSlotEntry] widgets for
/// `UiSlotIds.seriesDetail` inside a fault-isolated [GlassSlotHostWidget],
/// falling back cleanly to [SeriesTemporaryDetailPreviewWidget] wrapped in
/// [ModuleErrorBoundaryWidget] until Issue #13 injects the full Series Detail
/// experience.
final class SeriesDetailSlotContainerWidget extends ConsumerWidget {
  /// Creates a [SeriesDetailSlotContainerWidget].
  const SeriesDetailSlotContainerWidget({required this.series, super.key});

  /// Currently selected Jellyfin TV series item.
  final JellyfinSeriesItem series;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final List<GlassSlotEntry> injectedEntries = ref.watch(
      seriesSlotEntriesProvider(UiSlotIds.seriesDetail),
    );

    if (injectedEntries.isNotEmpty) {
      return GlassSlotHostWidget(
        slotId: UiSlotIds.seriesDetail,
        entries: injectedEntries,
        errorFallbackTitle: l10n.seriesErrorTitle,
        errorFallbackMessage: l10n.seriesErrorUnexpected,
        errorRetryLabel: l10n.seriesRetryAction,
      );
    }

    return ModuleErrorBoundaryWidget(
      moduleId: UiSlotIds.seriesDetail,
      moduleName: series.title,
      fallbackTitle: l10n.seriesErrorTitle,
      fallbackMessage: l10n.seriesErrorUnexpected,
      retryLabel: l10n.seriesRetryAction,
      builder: (BuildContext boundaryContext) {
        return SeriesTemporaryDetailPreviewWidget(series: series);
      },
    );
  }
}
