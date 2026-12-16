import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('WireguardKeyValidatorTest', () {
    final String validClientPrivateKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => index + 1)),
    );
    final String distinctPeerPublicKey = base64Encode(
      Uint8List.fromList(List<int>.generate(32, (int index) => 200 - index)),
    );

    // Context: Canonical 32-byte base64 keys, non-canonical pad-bit variants, and wrong-length base64 strings are validated.
    // Expected result: Canonical 44-character keys normalize cleanly, while non-canonical pad bits or wrong lengths return null.
    test('tryNormalizeKeyBase64_canonical32ByteKey_returnsNormalizedBase64', () {
      expect(
        WireguardKeyValidator.tryNormalizeKeyBase64(
          '  $validClientPrivateKey  ',
        ),
        validClientPrivateKey,
      );
      expect(
        WireguardKeyValidator.isValidKeyBase64(validClientPrivateKey),
        isTrue,
      );

      // 32 zero bytes encode canonically to `AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=`;
      // flipping the 43rd char from `A` to `B` sets non-canonical trailing pad bits.
      const String nonCanonicalPadBitKey =
          'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB=';
      expect(
        WireguardKeyValidator.tryNormalizeKeyBase64(nonCanonicalPadBitKey),
        isNull,
      );
      expect(
        WireguardKeyValidator.tryNormalizeKeyBase64(
          base64Encode(Uint8List(16)),
        ),
        isNull,
      );
      expect(WireguardKeyValidator.isValidKeyBase64('not-a-key'), isFalse);
    });

    // Context: Peer public key matches either the client private key verbatim, the derived client Curve25519 public key, or an independent peer key.
    // Expected result: Collisions return true for both verbatim and derived matches, and false for a distinct peer public key.
    test(
      'doesPeerKeyCollideWithClientKey_verbatimOrDerivedMatch_returnsTrue',
      () {
        final String derivedClientPublicKey =
            Curve25519PublicKeyDeriver.derivePublicKeyBase64(
              validClientPrivateKey,
            )!;

        expect(
          WireguardKeyValidator.doesPeerKeyCollideWithClientKey(
            clientPrivateKeyBase64: validClientPrivateKey,
            peerPublicKeyBase64: validClientPrivateKey,
          ),
          isTrue,
        );
        expect(
          WireguardKeyValidator.doesPeerKeyCollideWithClientKey(
            clientPrivateKeyBase64: validClientPrivateKey,
            peerPublicKeyBase64: derivedClientPublicKey,
          ),
          isTrue,
        );
        expect(
          WireguardKeyValidator.doesPeerKeyCollideWithClientKey(
            clientPrivateKeyBase64: validClientPrivateKey,
            peerPublicKeyBase64: distinctPeerPublicKey,
          ),
          isFalse,
        );
      },
    );
  });
}
