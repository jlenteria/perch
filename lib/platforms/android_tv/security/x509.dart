import 'dart:convert';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:pointycastle/asn1.dart';

/// Decodes the base64 body of a PEM block.
Uint8List pemToDer(String pem) {
  final body = const LineSplitter()
      .convert(pem)
      .where((line) => line.isNotEmpty && !line.startsWith('-----'))
      .join();
  return base64.decode(body);
}

/// Extracts the RSA public key from a DER-encoded X.509 certificate.
RSAPublicKey rsaPublicKeyFromCertificate(Uint8List der) {
  final certificate = ASN1Parser(der).nextObject() as ASN1Sequence;
  final tbsCertificate = certificate.elements!.first as ASN1Sequence;
  final fields = tbsCertificate.elements!;

  // TBSCertificate ::= SEQUENCE { [0] version OPTIONAL, serialNumber,
  //   signature, issuer, validity, subject, subjectPublicKeyInfo, ... }
  const explicitVersionTag = 0xA0;
  final hasVersion = fields.first.tag == explicitVersionTag;
  final subjectPublicKeyInfo = fields[hasVersion ? 6 : 5] as ASN1Sequence;

  return CryptoUtils.rsaPublicKeyFromDERBytes(
    subjectPublicKeyInfo.encodedBytes!,
  );
}

/// Unsigned big-endian encoding without leading zero bytes.
Uint8List unsignedBigEndian(BigInt value) {
  if (value.isNegative) {
    throw ArgumentError.value(value, 'value', 'must not be negative');
  }
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) hex = '0$hex';
  return Uint8List.fromList([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}
