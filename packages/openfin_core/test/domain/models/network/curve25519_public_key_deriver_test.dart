import 'dart:convert';
import 'dart:typed_data';

import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('Curve25519PublicKeyDeriverTest', () {
    final Uint8List rfc7748AlicePrivateKey = Uint8List.fromList(<int>[
      0x77,
      0x07,
      0x6d,
      0x0a,
      0x73,
      0x18,
      0xa5,
      0x7d,
      0x3c,
      0x16,
      0xc1,
      0x72,
      0x51,
      0xb2,
      0x66,
      0x45,
      0xdf,
      0x4c,
      0x2f,
      0x87,
      0xeb,
      0xc0,
      0x99,
      0x2a,
      0xb1,
      0x77,
      0xfb,
      0xa5,
      0x1d,
      0xb9,
      0x2c,
      0x2a,
    ]);
    final Uint8List rfc7748AliceExpectedPublicKey = Uint8List.fromList(<int>[
      0x85,
      0x20,
      0xf0,
      0x09,
      0x89,
      0x30,
      0xa7,
      0x54,
      0x74,
      0x8b,
      0x7d,
      0xdc,
      0xb4,
      0x3e,
      0xf7,
      0x5a,
      0x0d,
      0xbf,
      0x3a,
      0x0d,
      0x26,
      0x38,
      0x1a,
      0xf4,
      0xeb,
      0xa4,
      0xa9,
      0x8e,
      0xaa,
      0x9b,
      0x4e,
      0x6a,
    ]);

    final Uint8List rfc7748BobPrivateKey = Uint8List.fromList(<int>[
      0x5d,
      0xab,
      0x08,
      0x7e,
      0x62,
      0x4a,
      0x8a,
      0x4b,
      0x79,
      0xe1,
      0x7f,
      0x8b,
      0x83,
      0x80,
      0x0e,
      0xe6,
      0x6f,
      0x3b,
      0xb1,
      0x29,
      0x26,
      0x18,
      0xb6,
      0xfd,
      0x1c,
      0x2f,
      0x8b,
      0x27,
      0xff,
      0x88,
      0xe0,
      0xeb,
    ]);
    final Uint8List rfc7748BobExpectedPublicKey = Uint8List.fromList(<int>[
      0xde,
      0x9e,
      0xdb,
      0x7d,
      0x7b,
      0x7d,
      0xc1,
      0xb4,
      0xd3,
      0x5b,
      0x61,
      0xc2,
      0xec,
      0xe4,
      0x35,
      0x37,
      0x3f,
      0x83,
      0x43,
      0xc8,
      0x5b,
      0x78,
      0x67,
      0x4d,
      0xad,
      0xfc,
      0x7e,
      0x14,
      0x6f,
      0x88,
      0x2b,
      0x4f,
    ]);

    // Context: Official RFC 7748 Section 6.1 Alice and Bob 32-byte Curve25519 private keys are derived against basepoint 9.
    // Expected result: Both byte-array and base64 derivations match the exact RFC 7748 public keys without mutating input bytes.
    test('derivePublicKeyBase64_rfc7748Vector_returnsExpectedPublicKey', () {
      final Uint8List originalAliceCopy = Uint8List.fromList(
        rfc7748AlicePrivateKey,
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBytes(rfc7748AlicePrivateKey),
        rfc7748AliceExpectedPublicKey,
      );
      expect(rfc7748AlicePrivateKey, originalAliceCopy);

      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(
          '  ${base64Encode(rfc7748AlicePrivateKey)}  ',
        ),
        base64Encode(rfc7748AliceExpectedPublicKey),
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(
          base64Encode(rfc7748BobPrivateKey),
        ),
        base64Encode(rfc7748BobExpectedPublicKey),
      );
    });

    // Context: Empty strings, malformed base64 text, and decoded byte arrays shorter or longer than 32 bytes are supplied.
    // Expected result: Every invalid input returns null without throwing.
    test('derivePublicKeyBase64_invalidKeyLength_returnsNull', () {
      expect(Curve25519PublicKeyDeriver.derivePublicKeyBase64(''), isNull);
      expect(Curve25519PublicKeyDeriver.derivePublicKeyBase64('   '), isNull);
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64('%%%not-base64%%%'),
        isNull,
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(
          base64Encode(Uint8List(16)),
        ),
        isNull,
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(
          base64Encode(Uint8List(31)),
        ),
        isNull,
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBase64(
          base64Encode(Uint8List(33)),
        ),
        isNull,
      );
      expect(
        Curve25519PublicKeyDeriver.derivePublicKeyBytes(const <int>[1, 2, 3]),
        isNull,
      );
    });
  });
}
