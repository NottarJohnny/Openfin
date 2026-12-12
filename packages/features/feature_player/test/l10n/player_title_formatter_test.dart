import 'package:feature_player/src/l10n/player_title_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PlayerTitleFormatterTest', () {
    // Context: A TV episode with season 2, episode 5, and episode title is formatted.
    // Expected result: Formats strictly as 'S02E05 — Episode Title' without duplicating if already prefixed.
    test('formatTitle_tvEpisode_formatsZeroPaddedSeasonAndEpisode', () {
      expect(
        PlayerTitleFormatter.formatTitle(
          title: 'Episode Title',
          isSeries: true,
          seasonNumber: 2,
          episodeNumber: 5,
        ),
        'S02E05 — Episode Title',
      );
      expect(
        PlayerTitleFormatter.formatTitle(
          title: 'S02E05 — Episode Title',
          isSeries: true,
          seasonNumber: 2,
          episodeNumber: 5,
        ),
        'S02E05 — Episode Title',
      );
    });

    // Context: A movie title with surrounding whitespace is formatted.
    // Expected result: Returns the clean trimmed movie title without any season/episode prefix.
    test('formatTitle_movie_returnsCleanTrimmedTitle', () {
      expect(
        PlayerTitleFormatter.formatTitle(
          title: '  Dune: Part Two  ',
          isSeries: false,
        ),
        'Dune: Part Two',
      );
    });
  });
}
