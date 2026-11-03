import 'dart:convert';
import 'dart:io';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'x509.dart';

/// Self-signed client certificate presented to Android TVs.
///
/// The TV trusts the certificate after pairing, so a single identity is
/// generated on first use and reused for every Android TV.
class ClientIdentity {
  ClientIdentity._({required this.certificatePem, required this.privateKeyPem});

  final String certificatePem;
  final String privateKeyPem;

  static const _certificateKey = 'android_tv.client_certificate';
  static const _privateKeyKey = 'android_tv.client_private_key';
  static const _commonName = 'perch';
  static const _validityDays = 3650;

  static Future<ClientIdentity>? _instance;

  static Future<ClientIdentity> load() => _instance ??= _loadOrCreate();

  static Future<ClientIdentity> _loadOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    final certificate = prefs.getString(_certificateKey);
    final privateKey = prefs.getString(_privateKeyKey);
    if (certificate != null && privateKey != null) {
      return ClientIdentity._(
        certificatePem: certificate,
        privateKeyPem: privateKey,
      );
    }

    // RSA generation in pure Dart takes seconds; keep it off the UI isolate.
    final generated = await compute((_) => _generate(), null);
    await prefs.setString(_certificateKey, generated.certificatePem);
    await prefs.setString(_privateKeyKey, generated.privateKeyPem);
    return generated;
  }

  static ClientIdentity _generate() {
    final keyPair = CryptoUtils.generateRSAKeyPair();
    final privateKey = keyPair.privateKey as RSAPrivateKey;
    final publicKey = keyPair.publicKey as RSAPublicKey;
    final csr = X509Utils.generateRsaCsrPem(
      {'CN': _commonName},
      privateKey,
      publicKey,
    );
    return ClientIdentity._(
      certificatePem: X509Utils.generateSelfSignedCertificate(
        privateKey,
        csr,
        _validityDays,
      ),
      privateKeyPem: CryptoUtils.encodeRSAPrivateKeyToPemPkcs1(privateKey),
    );
  }

  SecurityContext createSecurityContext() =>
      SecurityContext(withTrustedRoots: false)
        ..useCertificateChainBytes(utf8.encode(certificatePem))
        ..usePrivateKeyBytes(utf8.encode(privateKeyPem));

  RSAPublicKey get publicKey =>
      rsaPublicKeyFromCertificate(pemToDer(certificatePem));
}
