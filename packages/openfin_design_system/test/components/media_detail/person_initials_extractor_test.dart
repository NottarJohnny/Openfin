import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('PersonInitialsExtractorTest', () {
    // Context: Multi-word person names including middle names and accented Unicode characters.
    // Expected result: extractInitials returns the uppercase first letter of the first and last letter-bearing words.
    test('extractInitials_multiWordName_returnsTwoUppercaseInitials', () {
      expect(PersonInitialsExtractor.extractInitials('Keanu Reeves'), 'KR');
      expect(
        PersonInitialsExtractor.extractInitials('  timothée hal chalamet  '),
        'TC',
      );
      expect(PersonInitialsExtractor.extractInitials('Élodie Yung'), 'ÉY');
    });

    // Context: Single-word stage names with optional leading punctuation or spaces.
    // Expected result: extractInitials returns a single uppercase initial.
    test('extractInitials_singleWordName_returnsSingleUppercaseInitial', () {
      expect(PersonInitialsExtractor.extractInitials('Zendaya'), 'Z');
      expect(PersonInitialsExtractor.extractInitials('  cher  '), 'C');
    });

    // Context: Blank, whitespace-only, numeric, or punctuation-only names containing no Unicode letters.
    // Expected result: extractInitials returns null so the portrait falls back to the person silhouette icon.
    test('extractInitials_punctuationOrBlankName_returnsNull', () {
      expect(PersonInitialsExtractor.extractInitials(''), isNull);
      expect(PersonInitialsExtractor.extractInitials('   '), isNull);
      expect(PersonInitialsExtractor.extractInitials('--- 42 !!!'), isNull);
    });
  });
}
