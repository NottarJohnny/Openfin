import 'package:feature_library/feature_library.dart';
import 'package:feature_library/src/l10n/library_movie_runtime_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('LibraryMovieRuntimeFormatterTest', () {
    // Context: runtimeMinutes is null, zero, or negative.
    // Expected result: Returns null so UI chips omit missing or invalid runtimes.
    test('format_nullOrNonPositiveMinutes_returnsNull', () async {
      final FeatureLibraryLocalizations en = await FeatureLibraryLocalizations
          .delegate
          .load(const Locale('en'));

      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: null,
          localizations: en,
        ),
        isNull,
      );
      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: 0,
          localizations: en,
        ),
        isNull,
      );
      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: -15,
          localizations: en,
        ),
        isNull,
      );
    });

    // Context: runtimeMinutes is under one hour or spans hours and minutes in EN and FR locales.
    // Expected result: Formats compact localized runtime labels for both locales.
    test('format_validMinutes_returnsLocalizedHoursAndMinutes', () async {
      final FeatureLibraryLocalizations en = await FeatureLibraryLocalizations
          .delegate
          .load(const Locale('en'));
      final FeatureLibraryLocalizations fr = await FeatureLibraryLocalizations
          .delegate
          .load(const Locale('fr'));

      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: 48,
          localizations: en,
        ),
        '48m',
      );
      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: 134,
          localizations: en,
        ),
        '2h 14m',
      );
      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: 48,
          localizations: fr,
        ),
        fr.libraryDetailRuntimeMinutesOnly(48),
      );
      expect(
        LibraryMovieRuntimeFormatter.format(
          runtimeMinutes: 134,
          localizations: fr,
        ),
        fr.libraryDetailRuntimeHoursMinutes(2, 14),
      );
    });
  });
}
