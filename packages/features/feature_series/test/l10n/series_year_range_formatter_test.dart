import 'package:feature_series/feature_series.dart';
import 'package:feature_series/src/l10n/series_year_range_formatter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('SeriesYearRangeFormatterTest', () {
    final FeatureSeriesLocalizations enLocalizations =
        lookupFeatureSeriesLocalizations(const Locale('en'));

    // Context: Series has a premiereYear and a strictly greater endYear (e.g., 2015 to 2022).
    // Expected result: Formats the span as '2015–2022' using localized seriesDetailYearRange.
    test('format_premiereAndEndYear_returnsYearRange', () {
      final String? formatted = SeriesYearRangeFormatter.format(
        premiereYear: 2015,
        endYear: 2022,
        status: JellyfinSeriesStatus.ended,
        localizations: enLocalizations,
      );

      expect(formatted, '2015–2022');
    });

    // Context: Continuing series has a premiereYear and no endYear.
    // Expected result: Formats the ongoing span as '2022–' using localized seriesDetailYearRangeOngoing.
    test('format_continuingSeriesWithoutEndYear_returnsOngoingRange', () {
      final String? formatted = SeriesYearRangeFormatter.format(
        premiereYear: 2022,
        endYear: null,
        status: JellyfinSeriesStatus.continuing,
        localizations: enLocalizations,
      );

      expect(formatted, '2022–');
    });

    // Context: Series aired in a single year (ended in same year as premiere, or unknown status without endYear).
    // Expected result: Formats as a single four-digit year string without a trailing dash.
    test('format_singleYearOrEndedSameYear_returnsSingleYear', () {
      final String? endedSameYear = SeriesYearRangeFormatter.format(
        premiereYear: 2019,
        endYear: 2019,
        status: JellyfinSeriesStatus.ended,
        localizations: enLocalizations,
      );
      final String? unknownStatusNoEnd = SeriesYearRangeFormatter.format(
        premiereYear: 2024,
        endYear: null,
        status: JellyfinSeriesStatus.unknown,
        localizations: enLocalizations,
      );

      expect(endedSameYear, '2019');
      expect(unknownStatusNoEnd, '2024');
    });

    // Context: Series has a null or non-positive premiereYear.
    // Expected result: Returns null so callers cleanly omit the year badge.
    test('format_missingPremiereYear_returnsNull', () {
      final String? missingYear = SeriesYearRangeFormatter.format(
        premiereYear: null,
        endYear: 2024,
        status: JellyfinSeriesStatus.ended,
        localizations: enLocalizations,
      );
      final String? zeroYear = SeriesYearRangeFormatter.format(
        premiereYear: 0,
        endYear: null,
        status: JellyfinSeriesStatus.continuing,
        localizations: enLocalizations,
      );

      expect(missingYear, isNull);
      expect(zeroYear, isNull);
    });
  });
}
