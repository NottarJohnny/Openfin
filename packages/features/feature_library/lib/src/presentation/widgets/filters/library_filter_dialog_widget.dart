import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/library_filter_dialog_result.dart';
import '../../../domain/library_filter_validation_result.dart';
import '../../../domain/library_filter_validator.dart';
import '../../../domain/library_tab.dart';
import '../../../l10n/generated/feature_library_localizations.dart';

/// Unified elevated Glass Filter Popup for the active Jellyfin Library tab
/// (`Movies` or `Series`).
///
/// Exposes:
/// - dynamic **Library Scope** chip selector (shown only when `>= 2` libraries
///   exist for the active tab; changing scope reloads genres non-blockingly and
///   clears any incompatible selected genre),
/// - **Sort By** (8 options across Title, Date Added, Release/Premiere Date,
///   and Community Rating),
/// - library-scoped **Genre** selector with non-blocking loading indicator and
///   inline **Retry** on failure,
/// - validated **Release / Premiere Year** range (`GlassRangeInputRowWidget`),
/// - validated **Minimum Community Rating** (`0.0 – 10.0`),
/// - **Watch Status** (`All`, `Unplayed`, `Played`),
/// - **Favorites Only** toggle,
/// - **Reset** and **Apply** actions.
final class LibraryFilterDialogWidget extends StatefulWidget {
  /// Creates a [LibraryFilterDialogWidget].
  const LibraryFilterDialogWidget({
    required this.activeTab,
    required this.libraries,
    required this.initialLibraryId,
    required this.initialMovieCriteria,
    required this.initialSeriesCriteria,
    required this.initialGenres,
    required this.shouldLoadInitialGenres,
    required this.onLoadGenresForLibrary,
    super.key,
  });

  /// Active Library tab determining Movie vs. Series sort/year labels.
  final LibraryTab activeTab;

  /// Available `(id, name)` Jellyfin libraries for [activeTab].
  final List<({String id, String name})> libraries;

  /// Currently committed sub-library scope, or `null` for *All Libraries*.
  final String? initialLibraryId;

  /// Initial movie criteria when [activeTab] is [LibraryTab.movies].
  final JellyfinMovieFilterCriteria initialMovieCriteria;

  /// Initial series criteria when [activeTab] is [LibraryTab.series].
  final JellyfinSeriesFilterCriteria initialSeriesCriteria;

  /// Cached `(id, name)` genres for [initialLibraryId] (may be empty).
  final List<({String id, String name})> initialGenres;

  /// Whether genres should be fetched immediately on dialog open.
  final bool shouldLoadInitialGenres;

  /// Async callback loading genres for a selected sub-library scope.
  /// Returns `null` when the request fails so the dialog displays an inline
  /// non-blocking Retry button.
  final Future<List<({String id, String name})>?> Function(String? libraryId)
  onLoadGenresForLibrary;

  /// Opens [LibraryFilterDialogWidget] modally for the **Movies** tab.
  static Future<LibraryFilterDialogResult<JellyfinMovieFilterCriteria>?>
  showForMovies({
    required BuildContext context,
    required List<JellyfinMovieLibrary> libraries,
    required String? initialLibraryId,
    required JellyfinMovieFilterCriteria initialCriteria,
    required List<JellyfinMovieGenre> initialGenres,
    required bool shouldLoadInitialGenres,
    required Future<List<({String id, String name})>?> Function(
      String? libraryId,
    )
    onLoadGenresForLibrary,
  }) async {
    final Object? result = await showDialog<Object>(
      context: context,
      builder: (BuildContext dialogContext) {
        return LibraryFilterDialogWidget(
          activeTab: LibraryTab.movies,
          libraries: <({String id, String name})>[
            for (final JellyfinMovieLibrary library in libraries)
              (id: library.id, name: library.name),
          ],
          initialLibraryId: initialLibraryId,
          initialMovieCriteria: initialCriteria,
          initialSeriesCriteria: JellyfinSeriesFilterCriteria.defaults,
          initialGenres: <({String id, String name})>[
            for (final JellyfinMovieGenre genre in initialGenres)
              (id: genre.id, name: genre.name),
          ],
          shouldLoadInitialGenres: shouldLoadInitialGenres,
          onLoadGenresForLibrary: onLoadGenresForLibrary,
        );
      },
    );
    return result is LibraryFilterDialogResult<JellyfinMovieFilterCriteria>
        ? result
        : null;
  }

  /// Opens [LibraryFilterDialogWidget] modally for the **Series** tab.
  static Future<LibraryFilterDialogResult<JellyfinSeriesFilterCriteria>?>
  showForSeries({
    required BuildContext context,
    required List<JellyfinSeriesLibrary> libraries,
    required String? initialLibraryId,
    required JellyfinSeriesFilterCriteria initialCriteria,
    required List<JellyfinSeriesGenre> initialGenres,
    required bool shouldLoadInitialGenres,
    required Future<List<({String id, String name})>?> Function(
      String? libraryId,
    )
    onLoadGenresForLibrary,
  }) async {
    final Object? result = await showDialog<Object>(
      context: context,
      builder: (BuildContext dialogContext) {
        return LibraryFilterDialogWidget(
          activeTab: LibraryTab.series,
          libraries: <({String id, String name})>[
            for (final JellyfinSeriesLibrary library in libraries)
              (id: library.id, name: library.name),
          ],
          initialLibraryId: initialLibraryId,
          initialMovieCriteria: JellyfinMovieFilterCriteria.defaults,
          initialSeriesCriteria: initialCriteria,
          initialGenres: <({String id, String name})>[
            for (final JellyfinSeriesGenre genre in initialGenres)
              (id: genre.id, name: genre.name),
          ],
          shouldLoadInitialGenres: shouldLoadInitialGenres,
          onLoadGenresForLibrary: onLoadGenresForLibrary,
        );
      },
    );
    return result is LibraryFilterDialogResult<JellyfinSeriesFilterCriteria>
        ? result
        : null;
  }

  @override
  State<LibraryFilterDialogWidget> createState() =>
      _LibraryFilterDialogWidgetState();
}

final class _LibraryFilterDialogWidgetState
    extends State<LibraryFilterDialogWidget> {
  String? _selectedLibraryId;
  late JellyfinMovieSortField _movieSortField;
  late JellyfinSeriesSortField _seriesSortField;
  late SortOrder _sortOrder;
  String? _selectedGenreId;
  late JellyfinWatchedFilter _watchedFilter;
  late bool _favoritesOnly;

  late List<({String id, String name})> _genres;
  bool _isLoadingGenres = false;
  bool _genreLoadFailed = false;
  int _genreLoadGeneration = 0;

  late final TextEditingController _yearFromController;
  late final TextEditingController _yearToController;
  late final TextEditingController _minRatingController;

  LibraryFilterValidationResult? _validationResult;

  bool get _isMoviesTab => widget.activeTab == LibraryTab.movies;

  @override
  void initState() {
    super.initState();
    _selectedLibraryId = widget.initialLibraryId;
    _genres = List<({String id, String name})>.unmodifiable(
      widget.initialGenres,
    );

    if (_isMoviesTab) {
      final JellyfinMovieFilterCriteria criteria = widget.initialMovieCriteria;
      _movieSortField = criteria.sortField;
      _seriesSortField = JellyfinSeriesSortField.title;
      _sortOrder = criteria.sortOrder;
      _selectedGenreId = criteria.genreId;
      _watchedFilter = criteria.watchedFilter;
      _favoritesOnly = criteria.favoritesOnly;
      _yearFromController = TextEditingController(
        text: criteria.releaseYearFrom?.toString() ?? '',
      );
      _yearToController = TextEditingController(
        text: criteria.releaseYearTo?.toString() ?? '',
      );
      _minRatingController = TextEditingController(
        text: criteria.minCommunityRating?.toString() ?? '',
      );
    } else {
      final JellyfinSeriesFilterCriteria criteria =
          widget.initialSeriesCriteria;
      _movieSortField = JellyfinMovieSortField.title;
      _seriesSortField = criteria.sortField;
      _sortOrder = criteria.sortOrder;
      _selectedGenreId = criteria.genreId;
      _watchedFilter = criteria.watchedFilter;
      _favoritesOnly = criteria.favoritesOnly;
      _yearFromController = TextEditingController(
        text: criteria.premiereYearFrom?.toString() ?? '',
      );
      _yearToController = TextEditingController(
        text: criteria.premiereYearTo?.toString() ?? '',
      );
      _minRatingController = TextEditingController(
        text: criteria.minCommunityRating?.toString() ?? '',
      );
    }

    if (widget.shouldLoadInitialGenres) {
      unawaited(_loadGenresForScope(_selectedLibraryId));
    }
  }

  @override
  void dispose() {
    _yearFromController.dispose();
    _yearToController.dispose();
    _minRatingController.dispose();
    super.dispose();
  }

  // WHY: Changing the sub-library scope inside the Filter Popup reloads genres
  // asynchronously for the newly selected library without blocking other
  // controls. A generation counter discards outdated responses if the user
  // taps multiple libraries quickly, and any previously chosen genre that does
  // not exist in the new library is automatically cleared.
  Future<void> _loadGenresForScope(String? libraryId) async {
    final int generation = ++_genreLoadGeneration;
    setState(() {
      _isLoadingGenres = true;
      _genreLoadFailed = false;
    });

    final List<({String id, String name})>? loadedGenres = await widget
        .onLoadGenresForLibrary(libraryId);

    if (!mounted || generation != _genreLoadGeneration) {
      return;
    }

    if (loadedGenres == null) {
      setState(() {
        _isLoadingGenres = false;
        _genreLoadFailed = true;
      });
      return;
    }

    final bool isSelectedGenreStillValid =
        _selectedGenreId == null ||
        loadedGenres.any((({String id, String name}) genre) {
          return genre.id == _selectedGenreId;
        });

    setState(() {
      _genres = List<({String id, String name})>.unmodifiable(loadedGenres);
      _isLoadingGenres = false;
      _genreLoadFailed = false;
      if (!isSelectedGenreStillValid) {
        _selectedGenreId = null;
      }
    });
  }

  void _handleLibraryScopeSelected(String? libraryId) {
    if (_selectedLibraryId == libraryId) {
      return;
    }
    setState(() {
      _selectedLibraryId = libraryId;
    });
    unawaited(_loadGenresForScope(libraryId));
  }

  void _handleApply() {
    final LibraryFilterValidationResult validation =
        LibraryFilterValidator.validate(
          rawYearFrom: _yearFromController.text,
          rawYearTo: _yearToController.text,
          rawMinRating: _minRatingController.text,
        );

    if (!validation.isValid) {
      setState(() {
        _validationResult = validation;
      });
      return;
    }

    if (_isMoviesTab) {
      Navigator.of(context).pop(
        LibraryFilterDialogResult<JellyfinMovieFilterCriteria>(
          selectedLibraryId: _selectedLibraryId,
          criteria: JellyfinMovieFilterCriteria(
            sortField: _movieSortField,
            sortOrder: _sortOrder,
            genreId: _selectedGenreId,
            releaseYearFrom: validation.yearFrom,
            releaseYearTo: validation.yearTo,
            minCommunityRating: validation.minCommunityRating,
            watchedFilter: _watchedFilter,
            favoritesOnly: _favoritesOnly,
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      LibraryFilterDialogResult<JellyfinSeriesFilterCriteria>(
        selectedLibraryId: _selectedLibraryId,
        criteria: JellyfinSeriesFilterCriteria(
          sortField: _seriesSortField,
          sortOrder: _sortOrder,
          genreId: _selectedGenreId,
          premiereYearFrom: validation.yearFrom,
          premiereYearTo: validation.yearTo,
          minCommunityRating: validation.minCommunityRating,
          watchedFilter: _watchedFilter,
          favoritesOnly: _favoritesOnly,
        ),
      ),
    );
  }

  void _handleReset() {
    if (_isMoviesTab) {
      Navigator.of(context).pop(
        const LibraryFilterDialogResult<JellyfinMovieFilterCriteria>(
          selectedLibraryId: null,
          criteria: JellyfinMovieFilterCriteria.defaults,
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      const LibraryFilterDialogResult<JellyfinSeriesFilterCriteria>(
        selectedLibraryId: null,
        criteria: JellyfinSeriesFilterCriteria.defaults,
      ),
    );
  }

  String? _resolveValidationError(
    String? errorKey,
    FeatureLibraryLocalizations l10n,
  ) {
    final int maxYear =
        DateTime.now().year + LibraryFilterValidator.maxFutureYearOffset;
    return switch (errorKey) {
      LibraryFilterValidator.invalidYearNumberKey =>
        l10n.libraryValidationInvalidYear,
      LibraryFilterValidator.yearOutOfBoundsKey =>
        l10n.libraryValidationYearOutOfBounds(
          LibraryFilterValidator.minSupportedYear,
          maxYear,
        ),
      LibraryFilterValidator.yearRangeInvertedKey =>
        l10n.libraryValidationYearRangeInverted,
      LibraryFilterValidator.invalidRatingNumberKey =>
        l10n.libraryValidationInvalidRating,
      LibraryFilterValidator.ratingOutOfBoundsKey =>
        l10n.libraryValidationRatingOutOfBounds,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FeatureLibraryLocalizations l10n = FeatureLibraryLocalizations.of(
      context,
    );
    final bool showLibraryScope = widget.libraries.length >= 2;

    final List<({String? value, String label})> libraryScopeOptions =
        <({String? value, String label})>[
          (value: null, label: l10n.libraryFilterAllLibrariesOption),
          for (final ({String id, String name}) library in widget.libraries)
            (value: library.id, label: library.name),
        ];

    final List<({String? value, String label})> genreOptions =
        <({String? value, String label})>[
          (value: null, label: l10n.libraryFilterAllGenresOption),
          for (final ({String id, String name}) genre in _genres)
            (value: genre.id, label: genre.name),
        ];

    final List<({JellyfinWatchedFilter value, String label})>
    watchStatusOptions = <({JellyfinWatchedFilter value, String label})>[
      (
        value: JellyfinWatchedFilter.all,
        label: l10n.libraryFilterWatchStatusAll,
      ),
      (
        value: JellyfinWatchedFilter.unwatched,
        label: l10n.libraryFilterWatchStatusUnplayed,
      ),
      (
        value: JellyfinWatchedFilter.watched,
        label: l10n.libraryFilterWatchStatusPlayed,
      ),
    ];

    final String? genreStatusMessage = _isLoadingGenres
        ? l10n.libraryFilterGenreLoading
        : (_genreLoadFailed ? l10n.libraryFilterGenreLoadFailed : null);

    return GlassModalDialogWidget(
      key: const ValueKey<String>('library_filter_dialog'),
      title: l10n.libraryFilterDialogTitle,
      closeTooltip: l10n.libraryFilterDialogCloseTooltip,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (showLibraryScope) ...<Widget>[
            GlassFilterChipSelectorWidget<String?>(
              key: const ValueKey<String>('library_filter_scope_selector'),
              sectionTitle: l10n.libraryFilterScopeSectionTitle,
              options: libraryScopeOptions,
              selectedValue: _selectedLibraryId,
              onSelected: _handleLibraryScopeSelected,
            ),
            const SizedBox(height: OpenfinSpacing.large),
          ],
          if (_isMoviesTab)
            GlassFilterChipSelectorWidget<
              ({JellyfinMovieSortField field, SortOrder order})
            >(
              sectionTitle: l10n.libraryFilterSortSectionTitle,
              options: _movieSortOptions(l10n),
              selectedValue: (field: _movieSortField, order: _sortOrder),
              onSelected:
                  (({JellyfinMovieSortField field, SortOrder order}) value) {
                    setState(() {
                      _movieSortField = value.field;
                      _sortOrder = value.order;
                    });
                  },
            )
          else
            GlassFilterChipSelectorWidget<
              ({JellyfinSeriesSortField field, SortOrder order})
            >(
              sectionTitle: l10n.libraryFilterSortSectionTitle,
              options: _seriesSortOptions(l10n),
              selectedValue: (field: _seriesSortField, order: _sortOrder),
              onSelected:
                  (({JellyfinSeriesSortField field, SortOrder order}) value) {
                    setState(() {
                      _seriesSortField = value.field;
                      _sortOrder = value.order;
                    });
                  },
            ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<String?>(
            key: const ValueKey<String>('library_filter_genre_selector'),
            sectionTitle: l10n.libraryFilterGenreSectionTitle,
            options: genreOptions,
            selectedValue: _selectedGenreId,
            statusMessage: genreStatusMessage,
            retryActionLabel: _genreLoadFailed
                ? l10n.libraryFilterGenreRetryAction
                : null,
            onRetry: _genreLoadFailed
                ? () => unawaited(_loadGenresForScope(_selectedLibraryId))
                : null,
            onSelected: (String? genreId) {
              setState(() {
                _selectedGenreId = genreId;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassRangeInputRowWidget(
            sectionTitle: _isMoviesTab
                ? l10n.libraryFilterReleaseYearSectionTitle
                : l10n.libraryFilterPremiereYearSectionTitle,
            minLabel: l10n.libraryFilterYearFromLabel,
            maxLabel: l10n.libraryFilterYearToLabel,
            minController: _yearFromController,
            maxController: _yearToController,
            minHintText: l10n.libraryFilterYearHint,
            maxHintText: l10n.libraryFilterYearHint,
            minFieldKey: const ValueKey<String>('library_filter_year_from'),
            maxFieldKey: const ValueKey<String>('library_filter_year_to'),
            errorText: _resolveValidationError(
              _validationResult?.yearRangeErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassTextFieldWidget(
            key: const ValueKey<String>('library_filter_min_rating'),
            label: l10n.libraryFilterMinRatingLabel,
            controller: _minRatingController,
            hintText: l10n.libraryFilterMinRatingHint,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            errorText: _resolveValidationError(
              _validationResult?.minRatingErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassFilterChipSelectorWidget<JellyfinWatchedFilter>(
            sectionTitle: l10n.libraryFilterWatchStatusSectionTitle,
            options: watchStatusOptions,
            selectedValue: _watchedFilter,
            onSelected: (JellyfinWatchedFilter value) {
              setState(() {
                _watchedFilter = value;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassSwitchTileWidget(
            key: const ValueKey<String>('library_filter_favorites_switch'),
            title: l10n.libraryFilterFavoritesOnlyTitle,
            subtitle: l10n.libraryFilterFavoritesOnlySubtitle,
            value: _favoritesOnly,
            onChanged: (bool isEnabled) {
              setState(() {
                _favoritesOnly = isEnabled;
              });
            },
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            key: const ValueKey<String>('library_filter_reset_button'),
            label: l10n.libraryFilterResetAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _handleReset,
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            key: const ValueKey<String>('library_filter_apply_button'),
            label: l10n.libraryFilterApplyAction,
            onPressed: _handleApply,
          ),
        ],
      ),
    );
  }

  List<
    ({({JellyfinMovieSortField field, SortOrder order}) value, String label})
  >
  _movieSortOptions(FeatureLibraryLocalizations l10n) {
    return <
      ({({JellyfinMovieSortField field, SortOrder order}) value, String label})
    >[
      (
        value: (
          field: JellyfinMovieSortField.title,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortTitleAsc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.title,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortTitleDesc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.dateAdded,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortDateAddedDesc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.dateAdded,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortDateAddedAsc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.releaseDate,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortReleaseDateDesc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.releaseDate,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortReleaseDateAsc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.communityRating,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortRatingDesc,
      ),
      (
        value: (
          field: JellyfinMovieSortField.communityRating,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortRatingAsc,
      ),
    ];
  }

  List<
    ({({JellyfinSeriesSortField field, SortOrder order}) value, String label})
  >
  _seriesSortOptions(FeatureLibraryLocalizations l10n) {
    return <
      ({({JellyfinSeriesSortField field, SortOrder order}) value, String label})
    >[
      (
        value: (
          field: JellyfinSeriesSortField.title,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortTitleAsc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.title,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortTitleDesc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.dateAdded,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortDateAddedDesc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.dateAdded,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortDateAddedAsc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.premiereDate,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortPremiereDateDesc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.premiereDate,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortPremiereDateAsc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.communityRating,
          order: SortOrder.descending,
        ),
        label: l10n.librarySortRatingDesc,
      ),
      (
        value: (
          field: JellyfinSeriesSortField.communityRating,
          order: SortOrder.ascending,
        ),
        label: l10n.librarySortRatingAsc,
      ),
    ];
  }
}
