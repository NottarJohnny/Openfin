import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('MediaCreditsTextFormatterTest', () {
    // Context: Input contains empty, single, and exactly 5 names.
    // Expected result: formatNames returns an empty string for empty input and joins up to 5 names with ", " without invoking the overflow suffix.
    test('formatNames_fiveOrFewerNames_joinsWithCommaAndNoOverflow', () {
      int overflowCalls = 0;
      String buildOverflow(int count) {
        overflowCalls += 1;
        return '+$count more';
      }

      expect(
        MediaCreditsTextFormatter.formatNames(
          names: const <String>[],
          overflowSuffixBuilder: buildOverflow,
        ),
        '',
      );
      expect(
        MediaCreditsTextFormatter.formatNames(
          names: const <String>['Denis Villeneuve'],
          overflowSuffixBuilder: buildOverflow,
        ),
        'Denis Villeneuve',
      );
      expect(
        MediaCreditsTextFormatter.formatNames(
          names: const <String>[
            'Writer One',
            'Writer Two',
            'Writer Three',
            'Writer Four',
            'Writer Five',
          ],
          overflowSuffixBuilder: buildOverflow,
        ),
        'Writer One, Writer Two, Writer Three, Writer Four, Writer Five',
      );
      expect(overflowCalls, 0);
    });

    // Context: Input contains 8 unique credit names exceeding the 5-name display cap.
    // Expected result: formatNames renders the first 5 names joined by ", " and appends the localized overflow suffix for the remaining 3 names.
    test(
      'formatNames_moreThanFiveNames_capsAtFiveAndAppendsOverflowSuffix',
      () {
        int? reportedOverflowCount;
        final String formattedEnglish = MediaCreditsTextFormatter.formatNames(
          names: const <String>[
            'Studio 1',
            'Studio 2',
            'Studio 3',
            'Studio 4',
            'Studio 5',
            'Studio 6',
            'Studio 7',
            'Studio 8',
          ],
          overflowSuffixBuilder: (int count) {
            reportedOverflowCount = count;
            return '+$count more';
          },
        );

        expect(reportedOverflowCount, 3);
        expect(
          formattedEnglish,
          'Studio 1, Studio 2, Studio 3, Studio 4, Studio 5 +3 more',
        );

        final String formattedFrench = MediaCreditsTextFormatter.formatNames(
          names: const <String>[
            'Studio 1',
            'Studio 2',
            'Studio 3',
            'Studio 4',
            'Studio 5',
            'Studio 6',
          ],
          overflowSuffixBuilder: (int count) => '+$count autres',
        );

        expect(
          formattedFrench,
          'Studio 1, Studio 2, Studio 3, Studio 4, Studio 5 +1 autres',
        );
      },
    );
  });
}
