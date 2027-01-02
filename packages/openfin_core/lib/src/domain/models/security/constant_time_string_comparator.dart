import 'dart:convert';

/// Pure-Dart constant-time string comparator preventing timing side channels
/// when validating sensitive tokens (such as 256-bit Phone Companion LAN
/// pairing tokens).
///
/// Compares UTF-8 byte representations across the full length of the longer
/// input without early return on mismatching bytes.
abstract final class ConstantTimeStringComparator {
  /// Returns `true` if and only if [first] and [second] have identical UTF-8
  /// byte sequences, evaluating in time independent of the first differing
  /// byte position.
  static bool equals(String first, String second) {
    final List<int> firstBytes = utf8.encode(first);
    final List<int> secondBytes = utf8.encode(second);

    if (firstBytes.isEmpty || secondBytes.isEmpty) {
      return firstBytes.isEmpty && secondBytes.isEmpty;
    }

    // WHY: XOR lengths into the accumulator and iterate across the maximum
    // length without short-circuiting so an attacker timing token validation
    // requests cannot deduce prefix matches byte-by-byte.
    int differenceMask = firstBytes.length ^ secondBytes.length;
    final int maxLength = firstBytes.length > secondBytes.length
        ? firstBytes.length
        : secondBytes.length;

    for (int index = 0; index < maxLength; index++) {
      final int firstByte = index < firstBytes.length ? firstBytes[index] : 0;
      final int secondByte = index < secondBytes.length
          ? secondBytes[index]
          : 0;
      differenceMask |= firstByte ^ secondByte;
    }

    return differenceMask == 0;
  }
}
