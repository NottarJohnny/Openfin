import 'generated/feature_library_localizations.dart';

/// Formats whole-minute movie durations into localized compact runtime strings
/// (for example `1h 42m` / `1 h 42 min` or `48m` / `48 min`).
abstract final class LibraryMovieRuntimeFormatter {
  /// Minutes per hour (`60`).
  static const int _minutesPerHour = 60;

  /// Returns a localized runtime label for [runtimeMinutes], or `null` when
  /// [runtimeMinutes] is `null` or non-positive.
  static String? format({
    required int? runtimeMinutes,
    required FeatureLibraryLocalizations localizations,
  }) {
    if (runtimeMinutes == null || runtimeMinutes <= 0) {
      return null;
    }

    final int hours = runtimeMinutes ~/ _minutesPerHour;
    final int remainingMinutes = runtimeMinutes % _minutesPerHour;
    if (hours > 0) {
      return localizations.libraryDetailRuntimeHoursMinutes(
        hours,
        remainingMinutes,
      );
    }
    return localizations.libraryDetailRuntimeMinutesOnly(remainingMinutes);
  }
}
