import 'dart:convert';
import 'dart:typed_data';

import 'curve25519_public_key_deriver.dart';

/// Pure-Dart validator for 32-byte base64 WireGuard Curve25519 and symmetric
/// pre-shared keys (`PrivateKey`, `PublicKey`, and `PresharedKey`).
abstract final class WireguardKeyValidator {
  /// Canonical length in bytes of every WireGuard key.
  static const int expectedKeyByteLength = 32;

  /// Canonical standard base64 string length for a 32-byte key (`44` chars).
  static const int expectedCanonicalBase64Length = 44;

  /// Decodes [rawBase64Key] if and only if it is valid standard base64 encoding
  /// a 32-byte WireGuard key.
  static Uint8List? tryDecodeKeyBytes(String rawBase64Key) {
    final String trimmed = rawBase64Key.trim();
    if (trimmed.length != expectedCanonicalBase64Length ||
        !trimmed.endsWith('=')) {
      return null;
    }

    final Uint8List decodedBytes;
    try {
      decodedBytes = base64Decode(trimmed);
    } on FormatException {
      return null;
    }

    if (decodedBytes.length != expectedKeyByteLength) {
      return null;
    }

    // Reject non-canonical trailing pad bits in the 43rd base64 character so
    // stored keys always round-trip deterministically.
    if (base64Encode(decodedBytes) != trimmed) {
      return null;
    }

    return decodedBytes;
  }

  /// Validates and returns the canonical 44-character base64 representation of
  /// [rawBase64Key], or `null` when invalid.
  static String? tryNormalizeKeyBase64(String rawBase64Key) {
    final Uint8List? decodedBytes = tryDecodeKeyBytes(rawBase64Key);
    if (decodedBytes == null) {
      return null;
    }
    return base64Encode(decodedBytes);
  }

  /// Returns `true` when [rawBase64Key] is a canonical 32-byte base64 WireGuard
  /// key.
  static bool isValidKeyBase64(String rawBase64Key) {
    return tryDecodeKeyBytes(rawBase64Key) != null;
  }

  /// Returns `true` when [peerPublicKeyBase64] mistakenly equals either
  /// [clientPrivateKeyBase64] verbatim or the client's Curve25519 public key
  /// derived from [clientPrivateKeyBase64].
  static bool doesPeerKeyCollideWithClientKey({
    required String clientPrivateKeyBase64,
    required String peerPublicKeyBase64,
  }) {
    final String? normalizedPrivateKey = tryNormalizeKeyBase64(
      clientPrivateKeyBase64,
    );
    final String? normalizedPeerPublicKey = tryNormalizeKeyBase64(
      peerPublicKeyBase64,
    );
    if (normalizedPrivateKey == null || normalizedPeerPublicKey == null) {
      return false;
    }

    if (normalizedPeerPublicKey == normalizedPrivateKey) {
      return true;
    }

    final String? derivedClientPublicKey =
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(normalizedPrivateKey);
    return derivedClientPublicKey != null &&
        derivedClientPublicKey == normalizedPeerPublicKey;
  }
}
