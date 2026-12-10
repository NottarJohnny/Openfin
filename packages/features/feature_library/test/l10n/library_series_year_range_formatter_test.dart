import 'package:feature_library/feature_library.dart';
import 'package:feature_library/src/l10n/library_series_year_range_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('LibrarySeriesYearRangeFormatterTest', () {
    // Context: premiereYear is null or non-positive.
    // Expected result: Returns null.
    test('format_missingOrNonPositivePremiereYear_returnsNull', () async {
      final FeatureLibraryLocalizations en = await FeatureLibraryLocalizations
          .delegate
          .load(const Locale('en'));

      expect(
        LibrarySeriesYearRangeFormatter.format(
          premiereYear: null,
          endYear: 2022,
          status: JellyfinSeriesStatus.ended,
          localizations: en,
        ),
        isNull,
      );
      expect(
        LibrarySeriesYearRangeFormatter.format(
          premiereYear: 0,
          endYear: null,
          status: JellyfinSeriesStatus.continuing,
          localizations: en,
        ),
        isNull,
      );
    });

    // Context: Series has distinct start and end years, is continuing (EN & FR), or ended in the same year.
    // Expected result: Formats 'YYYY–YYYY', 'YYYY–Present' / 'YYYY–En cours', or single 'YYYY' respectively.
    test(
      'format_endedContinuingAndSingleYearSeries_returnsExpectedLabels',
      () async {
        final FeatureLibraryLocalizations en = await FeatureLibraryLocalizations
            .delegate
            .load(const Locale('en'));
        final FeatureLibraryLocalizations fr = await FeatureLibraryLocalizations
            .delegate
            .load(const Locale('fr'));

        expect(
          LibrarySeriesYearRangeFormatter.format(
            premiereYear: 2015,
            endYear: 2022,
            status: JellyfinSeriesStatus.ended,
            localizations: en,
          ),
          '2015–2022',
        );
        expect(
          LibrarySeriesYearRangeFormatter.format(
            premiereYear: 2019,
            endYear: null,
            status: JellyfinSeriesStatus.continuing,
            localizations: en,
          ),
          '2019–Present',
        );
        expect(
          LibrarySeriesYearRangeFormatter.format(
            premiereYear: 2019,
            endYear: null,
            status: JellyfinSeriesStatus.continuing,
            localizations: fr,
          ),
          fr.libraryDetailYearRangeOngoing(2019),
        );
        expect(
          LibrarySeriesYearRangeFormatter.format(
            premiereYear: 2024,
            endYear: 2024,
            status: JellyfinSeriesStatus.ended,
            localizations: en,
          ),
          '2024',
        );
        expect(
          LibrarySeriesYearRangeFormatter.format(
            premiereYear: 2023,
            endYear: null,
            status: JellyfinSeriesStatus.unknown,
            localizations: en,
          ),
          '2023',
        );
      },
    );
  });
}
