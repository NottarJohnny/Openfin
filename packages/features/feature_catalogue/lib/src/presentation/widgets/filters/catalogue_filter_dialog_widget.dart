import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../domain/catalogue_filter_validation_result.dart';
import '../../../domain/catalogue_filter_validator.dart';
import '../../../l10n/catalogue_language_label_resolver.dart';
import '../../../l10n/generated/feature_catalogue_localizations.dart';
import 'catalogue_filter_chip_selector_widget.dart';
import 'catalogue_range_input_row_widget.dart';

/// Glass Filter Popup (Dialog) exposing core Seerr/TMDB sort and discovery
/// filters with inline range validation, Apply, Close, and one-tap Reset
/// actions.
final class CatalogueFilterDialogWidget extends StatefulWidget {
  /// Creates a [CatalogueFilterDialogWidget].
  const CatalogueFilterDialogWidget({
    required this.initialCriteria,
    required this.genres,
    required this.isLoadingGenres,
    required this.genreLoadFailed,
    super.key,
  });

  /// Currently applied filter criteria used to seed the dialog form.
  final SeerrCatalogueFilterCriteria initialCriteria;

  /// Localized TMDB genres for the active media type (`Movies` or `Series`).
  final List<SeerrGenre> genres;

  /// `true` while genres are still being fetched from Seerr.
  final bool isLoadingGenres;

  /// `true` when fetching genres failed.
  final bool genreLoadFailed;

  /// Opens [CatalogueFilterDialogWidget] modally and returns the validated
  /// [SeerrCatalogueFilterCriteria] on Apply/Reset, or `null` when dismissed.
  static Future<SeerrCatalogueFilterCriteria?> show({
    required BuildContext context,
    required SeerrCatalogueFilterCriteria initialCriteria,
    required List<SeerrGenre> genres,
    required bool isLoadingGenres,
    required bool genreLoadFailed,
  }) {
    return showDialog<SeerrCatalogueFilterCriteria>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CatalogueFilterDialogWidget(
          initialCriteria: initialCriteria,
          genres: genres,
          isLoadingGenres: isLoadingGenres,
          genreLoadFailed: genreLoadFailed,
        );
      },
    );
  }

  @override
  State<CatalogueFilterDialogWidget> createState() =>
      _CatalogueFilterDialogWidgetState();
}

final class _CatalogueFilterDialogWidgetState
    extends State<CatalogueFilterDialogWidget> {
  late SeerrCatalogueSortField _sortField;
  late SortOrder _sortOrder;
  int? _selectedGenreId;
  String? _selectedOriginalLanguage;

  late final TextEditingController _yearFromController;
  late final TextEditingController _yearToController;
  late final TextEditingController _minRatingController;
  late final TextEditingController _maxRatingController;
  late final TextEditingController _minVoteCountController;
  late final TextEditingController _minRuntimeController;
  late final TextEditingController _maxRuntimeController;

  CatalogueFilterValidationResult? _validationResult;

  @override
  void initState() {
    super.initState();
    final SeerrCatalogueFilterCriteria initial = widget.initialCriteria;
    _sortField = initial.sortField;
    _sortOrder = initial.sortOrder;
    _selectedGenreId = initial.genreId;
    _selectedOriginalLanguage = initial.originalLanguage;

    _yearFromController = TextEditingController(
      text: initial.releaseYearFrom?.toString() ?? '',
    );
    _yearToController = TextEditingController(
      text: initial.releaseYearTo?.toString() ?? '',
    );
    _minRatingController = TextEditingController(
      text: initial.minVoteAverage?.toString() ?? '',
    );
    _maxRatingController = TextEditingController(
      text: initial.maxVoteAverage?.toString() ?? '',
    );
    _minVoteCountController = TextEditingController(
      text: initial.minVoteCount?.toString() ?? '',
    );
    _minRuntimeController = TextEditingController(
      text: initial.minRuntimeMinutes?.toString() ?? '',
    );
    _maxRuntimeController = TextEditingController(
      text: initial.maxRuntimeMinutes?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _yearFromController.dispose();
    _yearToController.dispose();
    _minRatingController.dispose();
    _maxRatingController.dispose();
    _minVoteCountController.dispose();
    _minRuntimeController.dispose();
    _maxRuntimeController.dispose();
    super.dispose();
  }

  void _handleApply() {
    final CatalogueFilterValidationResult result =
        CatalogueFilterValidator.validate(
          sortField: _sortField,
          sortOrder: _sortOrder,
          genreId: _selectedGenreId,
          rawYearFrom: _yearFromController.text,
          rawYearTo: _yearToController.text,
          rawMinRating: _minRatingController.text,
          rawMaxRating: _maxRatingController.text,
          rawMinVoteCount: _minVoteCountController.text,
          rawMinRuntime: _minRuntimeController.text,
          rawMaxRuntime: _maxRuntimeController.text,
          originalLanguage: _selectedOriginalLanguage,
        );

    if (!result.isValid) {
      setState(() {
        _validationResult = result;
      });
      return;
    }

    Navigator.of(context).pop(result.criteria);
  }

  void _handleReset() {
    Navigator.of(context).pop(SeerrCatalogueFilterCriteria.defaults);
  }

  String? _resolveValidationError(
    String? errorKey,
    FeatureCatalogueLocalizations l10n,
  ) {
    return switch (errorKey) {
      CatalogueFilterValidator.invalidNumberKey =>
        l10n.catalogueValidationInvalidNumber,
      CatalogueFilterValidator.yearRangeInvalidKey =>
        l10n.catalogueValidationYearRangeInvalid,
      CatalogueFilterValidator.ratingOutOfBoundsKey =>
        l10n.catalogueValidationRatingOutOfBounds,
      CatalogueFilterValidator.ratingRangeInvalidKey =>
        l10n.catalogueValidationRatingRangeInvalid,
      CatalogueFilterValidator.voteCountNegativeKey =>
        l10n.catalogueValidationVoteCountNegative,
      CatalogueFilterValidator.runtimeNegativeKey =>
        l10n.catalogueValidationRuntimeNegative,
      CatalogueFilterValidator.runtimeRangeInvalidKey =>
        l10n.catalogueValidationRuntimeRangeInvalid,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );

    final List<
      ({({SeerrCatalogueSortField field, SortOrder order}) value, String label})
    >
    sortOptions =
        <
          ({
            ({SeerrCatalogueSortField field, SortOrder order}) value,
            String label,
          })
        >[
          (
            value: (
              field: SeerrCatalogueSortField.popularity,
              order: SortOrder.descending,
            ),
            label: l10n.catalogueSortPopularityDesc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.popularity,
              order: SortOrder.ascending,
            ),
            label: l10n.catalogueSortPopularityAsc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.releaseDate,
              order: SortOrder.descending,
            ),
            label: l10n.catalogueSortReleaseDateDesc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.releaseDate,
              order: SortOrder.ascending,
            ),
            label: l10n.catalogueSortReleaseDateAsc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.rating,
              order: SortOrder.descending,
            ),
            label: l10n.catalogueSortRatingDesc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.rating,
              order: SortOrder.ascending,
            ),
            label: l10n.catalogueSortRatingAsc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.title,
              order: SortOrder.ascending,
            ),
            label: l10n.catalogueSortTitleAsc,
          ),
          (
            value: (
              field: SeerrCatalogueSortField.title,
              order: SortOrder.descending,
            ),
            label: l10n.catalogueSortTitleDesc,
          ),
        ];

    final List<({int? value, String label})> genreOptions =
        <({int? value, String label})>[
          (value: null, label: l10n.catalogueFilterGenreAllOption),
          for (final SeerrGenre genre in widget.genres)
            (value: genre.id, label: genre.name),
        ];

    final List<({String? value, String label})> languageOptions =
        <({String? value, String label})>[
          (value: null, label: l10n.catalogueFilterLanguageAnyOption),
          for (final String code
              in CatalogueLanguageLabelResolver.supportedLanguageCodes)
            (
              value: code,
              label: CatalogueLanguageLabelResolver.resolveLabel(
                languageCode: code,
                localizations: l10n,
              ),
            ),
        ];

    final String? genreStatusMessage = widget.isLoadingGenres
        ? l10n.catalogueFilterGenreLoading
        : (widget.genreLoadFailed ? l10n.catalogueFilterGenreLoadFailed : null);

    return GlassModalDialogWidget(
      key: const ValueKey<String>('catalogue_filter_dialog'),
      title: l10n.catalogueFilterDialogTitle,
      closeTooltip: l10n.catalogueFilterDialogCloseTooltip,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CatalogueFilterChipSelectorWidget<
            ({SeerrCatalogueSortField field, SortOrder order})
          >(
            sectionTitle: l10n.catalogueFilterSortSectionTitle,
            options: sortOptions,
            selectedValue: (field: _sortField, order: _sortOrder),
            onSelected:
                (({SeerrCatalogueSortField field, SortOrder order}) selection) {
                  setState(() {
                    _sortField = selection.field;
                    _sortOrder = selection.order;
                  });
                },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          CatalogueFilterChipSelectorWidget<int?>(
            sectionTitle: l10n.catalogueFilterGenreSectionTitle,
            options: genreOptions,
            selectedValue: _selectedGenreId,
            statusMessage: genreStatusMessage,
            onSelected: (int? genreId) {
              setState(() {
                _selectedGenreId = genreId;
              });
            },
          ),
          const SizedBox(height: OpenfinSpacing.large),
          CatalogueRangeInputRowWidget(
            sectionTitle: l10n.catalogueFilterReleaseYearSectionTitle,
            minLabel: l10n.catalogueFilterYearFromLabel,
            maxLabel: l10n.catalogueFilterYearToLabel,
            minController: _yearFromController,
            maxController: _yearToController,
            minHintText: l10n.catalogueFilterYearHint,
            maxHintText: l10n.catalogueFilterYearHint,
            errorText: _resolveValidationError(
              _validationResult?.releaseYearErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          CatalogueRangeInputRowWidget(
            sectionTitle: l10n.catalogueFilterRatingSectionTitle,
            minLabel: l10n.catalogueFilterRatingMinLabel,
            maxLabel: l10n.catalogueFilterRatingMaxLabel,
            minController: _minRatingController,
            maxController: _maxRatingController,
            minHintText: l10n.catalogueFilterRatingHint,
            maxHintText: l10n.catalogueFilterRatingHint,
            allowDecimal: true,
            errorText: _resolveValidationError(
              _validationResult?.ratingErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          GlassTextFieldWidget(
            label: l10n.catalogueFilterMinVoteCountLabel,
            controller: _minVoteCountController,
            hintText: l10n.catalogueFilterMinVoteCountHint,
            keyboardType: TextInputType.number,
            errorText: _resolveValidationError(
              _validationResult?.minVoteCountErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          CatalogueRangeInputRowWidget(
            sectionTitle: l10n.catalogueFilterRuntimeSectionTitle,
            minLabel: l10n.catalogueFilterRuntimeMinLabel,
            maxLabel: l10n.catalogueFilterRuntimeMaxLabel,
            minController: _minRuntimeController,
            maxController: _maxRuntimeController,
            minHintText: l10n.catalogueFilterRuntimeHint,
            maxHintText: l10n.catalogueFilterRuntimeHint,
            errorText: _resolveValidationError(
              _validationResult?.runtimeErrorKey,
              l10n,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.large),
          CatalogueFilterChipSelectorWidget<String?>(
            sectionTitle: l10n.catalogueFilterOriginalLanguageSectionTitle,
            options: languageOptions,
            selectedValue: _selectedOriginalLanguage,
            onSelected: (String? languageCode) {
              setState(() {
                _selectedOriginalLanguage = languageCode;
              });
            },
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            key: const ValueKey<String>('catalogue_filter_reset_button'),
            label: l10n.catalogueFilterResetAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _handleReset,
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            key: const ValueKey<String>('catalogue_filter_apply_button'),
            label: l10n.catalogueFilterApplyAction,
            onPressed: _handleApply,
          ),
        ],
      ),
    );
  }
}
