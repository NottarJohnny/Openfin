import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';
import '../../providers/movies_notifier.dart';
import '../../providers/movies_view_state.dart';

/// Elevated Glass Filter Popup exposing Jellyfin native sort and filter
/// controls: Sort By, library-scoped Genre (with inline non-blocking Retry),
/// Watched Status, Favorites Only, Reset, and Apply.
final class MoviesFilterDialogWidget extends ConsumerStatefulWidget {
  /// Creates a [MoviesFilterDialogWidget].
  const MoviesFilterDialogWidget({required this.initialCriteria, super.key});

  /// Currently applied filter criteria used to seed the dialog form.
  final JellyfinMovieFilterCriteria initialCriteria;

  /// Opens [MoviesFilterDialogWidget] modally and returns the chosen
  /// [JellyfinMovieFilterCriteria] on Apply/Reset, or `null` when dismissed.
  static Future<JellyfinMovieFilterCriteria?> show({
    required BuildContext context,
    required JellyfinMovieFilterCriteria initialCriteria,
  }) {
    return showDialog<JellyfinMovieFilterCriteria>(
      context: context,
      builder: (BuildContext dialogContext) {
        return MoviesFilterDialogWidget(initialCriteria: initialCriteria);
      },
    );
  }

  @override
  ConsumerState<MoviesFilterDialogWidget> createState() =>
      _MoviesFilterDialogWidgetState();
}

final class _MoviesFilterDialogWidgetState
    extends ConsumerState<MoviesFilterDialogWidget> {
  late JellyfinMovieSortField _sortField;
  late SortOrder _sortOrder;
  String? _selectedGenreId;
  late JellyfinWatchedFilter _watchedFilter;
  late bool _favoritesOnly;

  @override
  void initState() {
    super.initState();
    final JellyfinMovieFilterCriteria initial = widget.initialCriteria;
    _sortField = initial.sortField;
    _sortOrder = initial.sortOrder;
    _selectedGenreId = initial.genreId;
    _watchedFilter = initial.watchedFilter;
    _favoritesOnly = initial.favoritesOnly;
  }

  void _handleApply() {
    Navigator.of(context).pop(
      JellyfinMovieFilterCriteria(
        sortField: _sortField,
        sortOrder: _sortOrder,
        genreId: _selectedGenreId,
        watchedFilter: _watchedFilter,
        favoritesOnly: _favoritesOnly,
      ),
    );
  }

  void _handleReset() {
    Navigator.of(context).pop(JellyfinMovieFilterCriteria.defaults);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final MoviesViewState viewState = ref.watch(moviesProvider);

    final List<
      ({({JellyfinMovieSortField field, SortOrder order}) value, String label})
    >
    sortOptions =
        <
          ({
            ({JellyfinMovieSortField field, SortOrder order}) value,
            String label,
          })
        >[
          (
            value: (
              field: JellyfinMovieSortField.title,
              order: SortOrder.ascending,
            ),
            label: l10n.moviesFilterSortTitleAsc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.title,
              order: SortOrder.descending,
            ),
            label: l10n.moviesFilterSortTitleDesc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.dateAdded,
              order: SortOrder.descending,
            ),
            label: l10n.moviesFilterSortDateAddedDesc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.dateAdded,
              order: SortOrder.ascending,
            ),
            label: l10n.moviesFilterSortDateAddedAsc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.releaseDate,
              order: SortOrder.descending,
            ),
            label: l10n.moviesFilterSortReleaseDateDesc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.releaseDate,
              order: SortOrder.ascending,
            ),
            label: l10n.moviesFilterSortReleaseDateAsc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.communityRating,
              order: SortOrder.descending,
            ),
            label: l10n.moviesFilterSortRatingDesc,
          ),
          (
            value: (
              field: JellyfinMovieSortField.communityRating,
              order: SortOrder.ascending,
            ),
            label: l10n.moviesFilterSortRatingAsc,
          ),
        ];

    final List<({String? value, String label})> genreOptions =
        <({String? value, String label})>[
          (value: null, label: l10n.moviesFilterGenreAllOption),
          for (final JellyfinMovieGenre genre in viewState.genres)
            (value: genre.id, label: genre.name),
        ];

    final List<({JellyfinWatchedFilter value, String label})> watchedOptions =
        <({JellyfinWatchedFilter value, String label})>[
          (
            value: JellyfinWatchedFilter.all,
            label: l10n.moviesFilterWatchedAll,
          ),
          (
            value: JellyfinWatchedFilter.unwatched,
            label: l10n.moviesFilterWatchedUnwatched,
          ),
          (
            value: JellyfinWatchedFilter.watched,
            label: l10n.moviesFilterWatchedPlayed,
          ),
        ];

    final String? genreStatusMessage = viewState.isLoadingGenres
        ? l10n.moviesFilterGenreLoading
        : (viewState.genreLoadFailed
              ? l10n.moviesFilterGenreUnavailable
              : null);

    return GlassModalDialogWidget(
      key: const ValueKey<String>('movies_filter_dialog'),
      title: l10n.moviesFilterDialogTitle,
      closeTooltip: l10n.moviesFilterCloseTooltip,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          GlassFilterChipSelectorWidget<
            ({JellyfinMovieSortField field, SortOrder order})
          >(
            sectionTitle: l10n.moviesFilterSortSectionTitle,
            options: sortOptions,
            selectedValue: (field: _sortField, order: _sortOrder),
            onSelected:
                (({JellyfinMovieSortField field, SortOrder order}) selection) {
                  setState(() {
                    _sortField = selection.field;
                    _sortOrder = selection.order;
                  });
                },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<String?>(
            sectionTitle: l10n.moviesFilterGenreSectionTitle,
            options: genreOptions,
            selectedValue: _selectedGenreId,
            statusMessage: genreStatusMessage,
            retryActionLabel: viewState.genreLoadFailed
                ? l10n.moviesFilterGenreRetryAction
                : null,
            onRetry: viewState.genreLoadFailed
                ? () => ref.read(moviesProvider.notifier).reloadGenres()
                : null,
            onSelected: (String? genreId) {
              setState(() {
                _selectedGenreId = genreId;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<JellyfinWatchedFilter>(
            sectionTitle: l10n.moviesFilterWatchedSectionTitle,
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
            key: const ValueKey<String>('movies_filter_favorites_switch'),
            title: l10n.moviesFilterFavoritesOnlyTitle,
            subtitle: l10n.moviesFilterFavoritesOnlySubtitle,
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
            key: const ValueKey<String>('movies_filter_reset_button'),
            label: l10n.moviesFilterResetAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _handleReset,
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            key: const ValueKey<String>('movies_filter_apply_button'),
            label: l10n.moviesFilterApplyAction,
            onPressed: _handleApply,
          ),
        ],
      ),
    );
  }
}
