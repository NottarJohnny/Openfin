import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_series_localizations.dart';
import '../../providers/series_notifier.dart';
import '../../providers/series_view_state.dart';

/// Elevated Glass Filter Popup exposing Jellyfin native TV series sort and
/// filter controls: Sort By, library-scoped Genre (with inline non-blocking
/// Retry), Watched Status, Favorites Only, Reset, and Apply.
final class SeriesFilterDialogWidget extends ConsumerStatefulWidget {
  /// Creates a [SeriesFilterDialogWidget].
  const SeriesFilterDialogWidget({required this.initialCriteria, super.key});

  /// Currently applied filter criteria used to seed the dialog form.
  final JellyfinSeriesFilterCriteria initialCriteria;

  /// Opens [SeriesFilterDialogWidget] modally and returns the chosen
  /// [JellyfinSeriesFilterCriteria] on Apply/Reset, or `null` when dismissed.
  static Future<JellyfinSeriesFilterCriteria?> show({
    required BuildContext context,
    required JellyfinSeriesFilterCriteria initialCriteria,
  }) {
    return showDialog<JellyfinSeriesFilterCriteria>(
      context: context,
      builder: (BuildContext dialogContext) {
        return SeriesFilterDialogWidget(initialCriteria: initialCriteria);
      },
    );
  }

  @override
  ConsumerState<SeriesFilterDialogWidget> createState() =>
      _SeriesFilterDialogWidgetState();
}

final class _SeriesFilterDialogWidgetState
    extends ConsumerState<SeriesFilterDialogWidget> {
  late JellyfinSeriesSortField _sortField;
  late SortOrder _sortOrder;
  String? _selectedGenreId;
  late JellyfinWatchedFilter _watchedFilter;
  late bool _favoritesOnly;

  @override
  void initState() {
    super.initState();
    final JellyfinSeriesFilterCriteria initial = widget.initialCriteria;
    _sortField = initial.sortField;
    _sortOrder = initial.sortOrder;
    _selectedGenreId = initial.genreId;
    _watchedFilter = initial.watchedFilter;
    _favoritesOnly = initial.favoritesOnly;
  }

  void _handleApply() {
    Navigator.of(context).pop(
      JellyfinSeriesFilterCriteria(
        sortField: _sortField,
        sortOrder: _sortOrder,
        genreId: _selectedGenreId,
        watchedFilter: _watchedFilter,
        favoritesOnly: _favoritesOnly,
      ),
    );
  }

  void _handleReset() {
    Navigator.of(context).pop(JellyfinSeriesFilterCriteria.defaults);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSeriesLocalizations l10n = FeatureSeriesLocalizations.of(
      context,
    );
    final SeriesViewState viewState = ref.watch(seriesProvider);

    final List<
      ({({JellyfinSeriesSortField field, SortOrder order}) value, String label})
    >
    sortOptions =
        <
          ({
            ({JellyfinSeriesSortField field, SortOrder order}) value,
            String label,
          })
        >[
          (
            value: (
              field: JellyfinSeriesSortField.title,
              order: SortOrder.ascending,
            ),
            label: l10n.seriesFilterSortTitleAsc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.title,
              order: SortOrder.descending,
            ),
            label: l10n.seriesFilterSortTitleDesc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.dateAdded,
              order: SortOrder.descending,
            ),
            label: l10n.seriesFilterSortDateAddedDesc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.dateAdded,
              order: SortOrder.ascending,
            ),
            label: l10n.seriesFilterSortDateAddedAsc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.premiereDate,
              order: SortOrder.descending,
            ),
            label: l10n.seriesFilterSortPremiereDateDesc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.premiereDate,
              order: SortOrder.ascending,
            ),
            label: l10n.seriesFilterSortPremiereDateAsc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.communityRating,
              order: SortOrder.descending,
            ),
            label: l10n.seriesFilterSortRatingDesc,
          ),
          (
            value: (
              field: JellyfinSeriesSortField.communityRating,
              order: SortOrder.ascending,
            ),
            label: l10n.seriesFilterSortRatingAsc,
          ),
        ];

    final List<({String? value, String label})> genreOptions =
        <({String? value, String label})>[
          (value: null, label: l10n.seriesFilterGenreAllOption),
          for (final JellyfinSeriesGenre genre in viewState.genres)
            (value: genre.id, label: genre.name),
        ];

    final List<({JellyfinWatchedFilter value, String label})> watchedOptions =
        <({JellyfinWatchedFilter value, String label})>[
          (
            value: JellyfinWatchedFilter.all,
            label: l10n.seriesFilterWatchedAll,
          ),
          (
            value: JellyfinWatchedFilter.unwatched,
            label: l10n.seriesFilterWatchedUnwatched,
          ),
          (
            value: JellyfinWatchedFilter.watched,
            label: l10n.seriesFilterWatchedPlayed,
          ),
        ];

    final String? genreStatusMessage = viewState.isLoadingGenres
        ? l10n.seriesFilterGenreLoading
        : (viewState.genreLoadFailed
              ? l10n.seriesFilterGenreUnavailable
              : null);

    return GlassModalDialogWidget(
      key: const ValueKey<String>('series_filter_dialog'),
      title: l10n.seriesFilterDialogTitle,
      closeTooltip: l10n.seriesFilterCloseTooltip,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlassFilterChipSelectorWidget<
            ({JellyfinSeriesSortField field, SortOrder order})
          >(
            sectionTitle: l10n.seriesFilterSortSectionTitle,
            options: sortOptions,
            selectedValue: (field: _sortField, order: _sortOrder),
            onSelected:
                (({JellyfinSeriesSortField field, SortOrder order}) selection) {
                  setState(() {
                    _sortField = selection.field;
                    _sortOrder = selection.order;
                  });
                },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<String?>(
            sectionTitle: l10n.seriesFilterGenreSectionTitle,
            options: genreOptions,
            selectedValue: _selectedGenreId,
            statusMessage: genreStatusMessage,
            retryActionLabel: viewState.genreLoadFailed
                ? l10n.seriesFilterGenreRetryAction
                : null,
            onRetry: viewState.genreLoadFailed
                ? () => ref.read(seriesProvider.notifier).reloadGenres()
                : null,
            onSelected: (String? genreId) {
              setState(() {
                _selectedGenreId = genreId;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<JellyfinWatchedFilter>(
            sectionTitle: l10n.seriesFilterWatchedSectionTitle,
            options: watchedOptions,
            selectedValue: _watchedFilter,
            onSelected: (JellyfinWatchedFilter watchedSelection) {
              setState(() {
                _watchedFilter = watchedSelection;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassSwitchTileWidget(
            key: const ValueKey<String>('series_filter_favorites_switch'),
            title: l10n.seriesFilterFavoritesOnlyTitle,
            subtitle: l10n.seriesFilterFavoritesOnlySubtitle,
            value: _favoritesOnly,
            onChanged: (bool nextValue) {
              setState(() {
                _favoritesOnly = nextValue;
              });
            },
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            key: const ValueKey<String>('series_filter_reset_button'),
            label: l10n.seriesFilterResetAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _handleReset,
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            key: const ValueKey<String>('series_filter_apply_button'),
            label: l10n.seriesFilterApplyAction,
            onPressed: _handleApply,
          ),
        ],
      ),
    );
  }
}
