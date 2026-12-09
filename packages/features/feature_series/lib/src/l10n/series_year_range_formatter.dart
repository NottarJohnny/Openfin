import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_series_localizations.dart';

/// Formats Jellyfin TV series premiere year, optional end year, and broadcast
/// [JellyfinSeriesStatus] into concise localized display strings
/// (`YYYY–YYYY`, `YYYY–`, or `YYYY`).
abstract final class SeriesYearRangeFormatter {
  /// Formats [premiereYear], [endYear], and [status] using [localizations].
  ///
  /// ### Formatting Rules
  /// - Missing or non-positive [premiereYear] returns `null`.
  /// - When [endYear] is strictly greater than [premiereYear], renders
  ///   `seriesDetailYearRange(premiereYear, endYear)` (e.g., `2016–2022`).
  /// - When [status] is [JellyfinSeriesStatus.continuing] and no distinct
  ///   [endYear] is present, renders `seriesDetailYearRangeOngoing(premiereYear)`
  ///   (e.g., `2016–`).
  /// - Otherwise (single-year run, ended in the same year, or unknown status
  ///   without end year), renders the single four-digit year (`'2024'`).
  static String? format({
    required int? premiereYear,
    required int? endYear,
    required JellyfinSeriesStatus status,
    required FeatureSeriesLocalizations localizations,
  }) {
    if (premiereYear == null || premiereYear <= 0) {
      return null;
    }

    if (endYear != null && endYear > premiereYear) {
      return localizations.seriesDetailYearRange(premiereYear, endYear);
    }

    if (status == JellyfinSeriesStatus.continuing) {
      return localizations.seriesDetailYearRangeOngoing(premiereYear);
    }

    return '$premiereYear';
  }
}
