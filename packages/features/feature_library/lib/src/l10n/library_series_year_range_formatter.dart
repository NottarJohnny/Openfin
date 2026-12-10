import 'package:openfin_core/openfin_core.dart';

import 'generated/feature_library_localizations.dart';

/// Formats Jellyfin TV series premiere year, optional end year, and broadcast
/// [JellyfinSeriesStatus] into concise localized display strings
/// (`YYYY–YYYY`, `YYYY–Present` / `YYYY–En cours`, or `YYYY`).
abstract final class LibrarySeriesYearRangeFormatter {
  /// Formats [premiereYear], [endYear], and [status] using [localizations].
  ///
  /// ### Formatting Rules
  /// - Missing or non-positive [premiereYear] returns `null`.
  /// - When [endYear] is strictly greater than [premiereYear], renders
  ///   `libraryDetailYearRange(premiereYear, endYear)` (e.g., `2016–2022`).
  /// - When [status] is [JellyfinSeriesStatus.continuing] and no distinct
  ///   [endYear] is present, renders
  ///   `libraryDetailYearRangeOngoing(premiereYear)` (e.g., `2019–Present`).
  /// - Otherwise (single-year run, ended in the same year, or unknown status
  ///   without end year), renders the single four-digit year (`'2024'`).
  static String? format({
    required int? premiereYear,
    required int? endYear,
    required JellyfinSeriesStatus status,
    required FeatureLibraryLocalizations localizations,
  }) {
    if (premiereYear == null || premiereYear <= 0) {
      return null;
    }

    if (endYear != null && endYear > premiereYear) {
      return localizations.libraryDetailYearRange(premiereYear, endYear);
    }

    if (status == JellyfinSeriesStatus.continuing) {
      return localizations.libraryDetailYearRangeOngoing(premiereYear);
    }

    return '$premiereYear';
  }
}
