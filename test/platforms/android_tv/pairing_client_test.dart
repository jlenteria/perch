import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/platforms/android_tv/pairing_client.dart';
import 'package:perch/platforms/android_tv/security/x509.dart';
import 'package:pointycastle/digests/sha256.dart';

void main() {
  group('normaliseCode', () {
    test('trims and upper-cases', () {
      expect(AndroidTvPairingClient.normaliseCode(' a1b2c3 '), 'A1B2C3');
    });

    test('treats null or empty as cancelled', () {
      expect(
        () => AndroidTvPairingClient.normaliseCode(null),
        throwsA(isA<TvPairingException>()),
      );
      expect(
        () => AndroidTvPairingClient.normaliseCode(''),
        throwsA(isA<TvPairingException>()),
      );
    });

    test('rejects non-hex or wrong length codes', () {
      expect(
        () => AndroidTvPairingClient.normaliseCode('XYZ123'),
        throwsA(isA<TvPairingException>()),
      );
      expect(
        () => AndroidTvPairingClient.normaliseCode('ABC'),
        throwsA(isA<TvPairingException>()),
      );
    });
  });

  group('computeSecret', () {
    // Small keys keep the test fast; the algorithm is independent of size.
    final client =
        CryptoUtils.generateRSAKeyPair(keySize: 512).publicKey as RSAPublicKey;
    final server =
        CryptoUtils.generateRSAKeyPair(keySize: 512).publicKey as RSAPublicKey;
    const nonce = [0x12, 0x34];

    Uint8List expectedHash() {
      final input = BytesBuilder()
        ..add(unsignedBigEndian(client.modulus!))
        ..add(unsignedBigEndian(client.publicExponent!))
        ..add(unsignedBigEndian(server.modulus!))
        ..add(unsignedBigEndian(server.publicExponent!))
        ..add(nonce);
      return SHA256Digest().process(input.toBytes());
    }

    String codeWithChecksum(int checksum) => [
      checksum,
      ...nonce,
    ].map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();

    test('returns the hash when the checksum byte matches', () {
      final hash = expectedHash();
      final secret = AndroidTvPairingClient.computeSecret(
        clientKey: client,
        serverKey: server,
        code: codeWithChecksum(hash.first),
      );
      expect(secret, hash);
    });

    test('rejects a mistyped code', () {
      final wrongChecksum = (expectedHash().first + 1) % 256;
      expect(
        () => AndroidTvPairingClient.computeSecret(
          clientKey: client,
          serverKey: server,
          code: codeWithChecksum(wrongChecksum),
        ),
        throwsA(isA<TvPairingException>()),
      );
    });
  });

  test('unsignedBigEndian drops sign padding', () {
    expect(unsignedBigEndian(BigInt.from(65537)), [0x01, 0x00, 0x01]);
    expect(unsignedBigEndian(BigInt.from(255)), [0xFF]);
  });
}
