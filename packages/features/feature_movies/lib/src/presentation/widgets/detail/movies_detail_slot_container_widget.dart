import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';
import '../../providers/movies_slot_entries_provider.dart';
import 'movies_temporary_detail_preview_widget.dart';

/// Official injectable Detail container hosting `UiSlotIds.moviesDetail`.
///
/// Renders any externally registered [GlassSlotEntry] widgets for
/// `UiSlotIds.moviesDetail` inside a fault-isolated [GlassSlotHostWidget],
/// falling back cleanly to [MoviesTemporaryDetailPreviewWidget] wrapped in
/// [ModuleErrorBoundaryWidget] until Issue #13 injects the full Movie Detail
/// experience.
final class MoviesDetailSlotContainerWidget extends ConsumerWidget {
  /// Creates a [MoviesDetailSlotContainerWidget].
  const MoviesDetailSlotContainerWidget({required this.movie, super.key});

  /// Currently selected Jellyfin movie item.
  final JellyfinMovieItem movie;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final List<GlassSlotEntry> injectedEntries = ref.watch(
      moviesSlotEntriesProvider(UiSlotIds.moviesDetail),
    );

    if (injectedEntries.isNotEmpty) {
      return GlassSlotHostWidget(
        slotId: UiSlotIds.moviesDetail,
        entries: injectedEntries,
        errorFallbackTitle: l10n.moviesErrorTitle,
        errorFallbackMessage: l10n.moviesErrorUnexpected,
        errorRetryLabel: l10n.moviesRetryAction,
      );
    }

    return ModuleErrorBoundaryWidget(
      moduleId: UiSlotIds.moviesDetail,
      moduleName: movie.title,
      fallbackTitle: l10n.moviesErrorTitle,
      fallbackMessage: l10n.moviesErrorUnexpected,
      retryLabel: l10n.moviesRetryAction,
      builder: (BuildContext boundaryContext) {
        return MoviesTemporaryDetailPreviewWidget(movie: movie);
      },
    );
  }
}
