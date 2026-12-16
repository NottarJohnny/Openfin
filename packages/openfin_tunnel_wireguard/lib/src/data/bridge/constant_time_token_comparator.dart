import 'dart:convert';

/// Constant-time token comparator protecting `LoopbackCapabilityBridgeServer`
/// against timing side-channel probing by unprivileged local processes.
abstract final class ConstantTimeTokenComparator {
  /// Compares [candidateToken] against [expectedToken] in time proportional
  /// strictly to `expectedToken.length`, returning `true` only when both are
  /// non-empty and byte-for-byte identical.
  static bool equals(String candidateToken, String expectedToken) {
    final List<int> expectedBytes = utf8.encode(expectedToken);
    if (expectedBytes.isEmpty) {
      return false;
    }
    final List<int> candidateBytes = utf8.encode(candidateToken);

    // WHY: Seed `accumulatedXor` with the length difference and always iterate
    // over `expectedBytes.length` without early exit so execution duration does
    // not reveal how many leading bytes of the 256-bit capability token matched.
    int accumulatedXor = candidateBytes.length ^ expectedBytes.length;
    for (int index = 0; index < expectedBytes.length; index++) {
      final int candidateByte = index < candidateBytes.length
          ? candidateBytes[index]
          : 0;
      accumulatedXor |= candidateByte ^ expectedBytes[index];
    }

    return accumulatedXor == 0;
  }
}
