import 'dart:convert';
import 'dart:typed_data';

/// Pure-Dart RFC 7748 `X25519` Curve25519 public-key deriver used to verify
/// that a WireGuard profile's `[Peer] PublicKey` does not accidentally equal
/// the client's own public key derived from `[Interface] PrivateKey`.
abstract final class Curve25519PublicKeyDeriver {
  /// Byte length of all Curve25519 WireGuard private and public keys.
  static const int keyByteLength = 32;

  /// Field prime $p = 2^{255} - 19$ defining $GF(2^{255} - 19)$.
  static final BigInt _prime = (BigInt.one << 255) - BigInt.from(19);

  /// Montgomery curve constant $a24 = (486662 - 2) / 4 = 121665$ per RFC 7748 §5.
  static final BigInt _a24 = BigInt.from(121665);

  /// Canonical Curve25519 basepoint $u = 9$.
  static final BigInt _basePointU = BigInt.from(9);

  /// Mask `0xFF` used during little-endian 32-byte field serialization.
  static final BigInt _byteMask = BigInt.from(0xFF);

  /// Derives the 32-byte base64-encoded Curve25519 public key corresponding to
  /// [rawPrivateKeyBase64], returning `null` if [rawPrivateKeyBase64] is not a
  /// valid 32-byte base64 key.
  static String? derivePublicKeyBase64(String rawPrivateKeyBase64) {
    final String trimmed = rawPrivateKeyBase64.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final Uint8List privateBytes;
    try {
      privateBytes = base64Decode(trimmed);
    } on FormatException {
      return null;
    }

    final Uint8List? derivedBytes = derivePublicKeyBytes(privateBytes);
    if (derivedBytes == null) {
      return null;
    }
    return base64Encode(derivedBytes);
  }

  /// Computes `X25519(privateKeyBytes, 9)` per RFC 7748 §5, returning `null` if
  /// [privateKeyBytes] is not exactly [keyByteLength] (`32`) bytes long.
  static Uint8List? derivePublicKeyBytes(List<int> privateKeyBytes) {
    if (privateKeyBytes.length != keyByteLength) {
      return null;
    }

    // WHY (RFC 7748 §5 `decodeScalar25519`):
    // 1. Clear the lowest 3 bits (`b[0] &= 248`) so the scalar is a multiple of
    //    the Curve25519 cofactor 8, preventing small-subgroup leaks.
    // 2. Clear bit 255 (`b[31] &= 127`) and set bit 254 (`b[31] |= 64`) so the
    //    highest active bit sits at fixed position 254 for constant-iteration
    //    Montgomery ladder evaluation.
    final Uint8List clampedScalarBytes = Uint8List.fromList(privateKeyBytes);
    clampedScalarBytes[0] &= 248;
    clampedScalarBytes[31] = (clampedScalarBytes[31] & 127) | 64;

    BigInt scalar = BigInt.zero;
    for (int index = keyByteLength - 1; index >= 0; index--) {
      scalar = (scalar << 8) | BigInt.from(clampedScalarBytes[index]);
    }

    // Step-by-step projective Montgomery ladder (`(X : Z)` coordinates over
    // `GF(2^255 - 19)`) from bit 254 down to bit 0:
    final BigInt x1 = _basePointU;
    BigInt x2 = BigInt.one;
    BigInt z2 = BigInt.zero;
    BigInt x3 = _basePointU;
    BigInt z3 = BigInt.one;
    int previousBit = 0;

    for (int bitIndex = 254; bitIndex >= 0; bitIndex--) {
      final int currentBit = ((scalar >> bitIndex) & BigInt.one).toInt();
      final int shouldSwap = previousBit ^ currentBit;
      if (shouldSwap == 1) {
        final BigInt swappedX = x2;
        x2 = x3;
        x3 = swappedX;

        final BigInt swappedZ = z2;
        z2 = z3;
        z3 = swappedZ;
      }
      previousBit = currentBit;

      final BigInt sumA = (x2 + z2) % _prime;
      final BigInt sumASquared = (sumA * sumA) % _prime;
      final BigInt diffB = (x2 - z2) % _prime;
      final BigInt diffBSquared = (diffB * diffB) % _prime;
      final BigInt diffE = (sumASquared - diffBSquared) % _prime;
      final BigInt sumC = (x3 + z3) % _prime;
      final BigInt diffD = (x3 - z3) % _prime;
      final BigInt productDA = (diffD * sumA) % _prime;
      final BigInt productCB = (sumC * diffB) % _prime;

      final BigInt addedDACB = (productDA + productCB) % _prime;
      final BigInt subDACB = (productDA - productCB) % _prime;

      x3 = (addedDACB * addedDACB) % _prime;
      z3 = (x1 * ((subDACB * subDACB) % _prime)) % _prime;
      x2 = (sumASquared * diffBSquared) % _prime;
      z2 = (diffE * ((sumASquared + (_a24 * diffE)) % _prime)) % _prime;
    }

    if (previousBit == 1) {
      final BigInt swappedX = x2;
      x2 = x3;
      x3 = swappedX;

      final BigInt swappedZ = z2;
      z2 = z3;
      z3 = swappedZ;
    }

    // Convert projective `(x2 : z2)` back to affine `u = x2 * z2^(p - 2) mod p`
    // via Fermat's Little Theorem and encode in 32-byte little-endian order.
    final BigInt z2Inverse = z2.modPow(_prime - BigInt.two, _prime);
    final BigInt affineU = (x2 * z2Inverse) % _prime;

    final Uint8List publicKeyBytes = Uint8List(keyByteLength);
    for (int index = 0; index < keyByteLength; index++) {
      publicKeyBytes[index] = ((affineU >> (8 * index)) & _byteMask).toInt();
    }
    return publicKeyBytes;
  }
}
