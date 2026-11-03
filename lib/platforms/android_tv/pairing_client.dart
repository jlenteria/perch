import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:pointycastle/digests/sha256.dart';

import '../../core/errors/tv_exception.dart';
import '../../core/tv_controller.dart';
import 'protocol/messages.dart';
import 'protocol/protobuf.dart';
import 'security/client_identity.dart';
import 'security/x509.dart';

/// Runs the one-time pairing handshake on port 6467.
///
/// request → option → configuration (the TV now shows a code) → secret.
/// On success the TV trusts [identity]'s certificate for remote sessions.
class AndroidTvPairingClient {
  static const _wrongCode = TvPairingException(
    "That code doesn't match the one on the TV. Tap Reconnect to get a new "
    'code and try again.',
    title: 'Wrong code',
  );

  AndroidTvPairingClient({required this.host, required this.identity});

  static const port = 6467;
  static const _clientName = 'Perch';
  static const _stepTimeout = Duration(seconds: 10);
  static final _codePattern = RegExp(r'^[0-9A-F]{6}$');

  final String host;
  final ClientIdentity identity;

  /// [onCodeDisplayed] fires once the TV is showing the code, right before
  /// [codeProvider] is asked for it.
  Future<void> pair({
    required PairingCodeProvider codeProvider,
    VoidCallback? onCodeDisplayed,
  }) async {
    final socket = await SecureSocket.connect(
      host,
      port,
      context: identity.createSecurityContext(),
      onBadCertificate: (_) => true,
      timeout: const Duration(seconds: 5),
    );
    final replies = StreamIterator(
      socket.expand(DelimitedFrameDecoder().add).map(ProtoMessage.decode),
    );

    Future<void> exchange(Uint8List message) async {
      socket.add(message);
      await socket.flush();
      if (!await replies.moveNext().timeout(_stepTimeout)) {
        throw const TvPairingException(
          'The TV closed the pairing screen. Tap Reconnect to start again.',
        );
      }
      final status = PairingMessages.statusOf(replies.current);
      if (status != PairingMessages.statusOk) {
        throw status == PairingMessages.statusBadSecret
            ? _wrongCode
            : const TvPairingException(
                'The TV declined to pair. Tap Reconnect and enter the code '
                'shown on the TV.',
              );
      }
    }

    try {
      final serverCertificate = socket.peerCertificate?.der;
      if (serverCertificate == null) {
        throw const TvPairingException(
          "The TV didn't identify itself securely, so pairing was stopped. "
          'Restart the TV and try again.',
        );
      }

      await exchange(PairingMessages.request(_clientName));
      await exchange(PairingMessages.option());
      await exchange(PairingMessages.configuration());

      onCodeDisplayed?.call();
      final code = normaliseCode(await codeProvider());

      final secret = computeSecret(
        clientKey: identity.publicKey,
        serverKey: rsaPublicKeyFromCertificate(serverCertificate),
        code: code,
      );
      await exchange(PairingMessages.secret(secret));
    } finally {
      await replies.cancel();
      socket.destroy();
    }
  }

  @visibleForTesting
  static String normaliseCode(String? input) {
    final code = input?.trim().toUpperCase() ?? '';
    if (code.isEmpty) {
      throw const TvPairingException(
        'Pairing was cancelled. Tap Reconnect whenever you want to pair.',
        title: 'Pairing cancelled',
      );
    }
    if (!_codePattern.hasMatch(code)) {
      throw const TvPairingException(
        'The code is 6 characters, using the digits 0-9 and letters A-F.',
        title: 'Check the code',
      );
    }
    return code;
  }

  /// SHA-256 over both public keys and the code's last two bytes. The code's
  /// first byte must equal the first byte of the hash, which lets us reject a
  /// mistyped code before sending it.
  @visibleForTesting
  static Uint8List computeSecret({
    required RSAPublicKey clientKey,
    required RSAPublicKey serverKey,
    required String code,
  }) {
    final codeBytes = [
      for (var i = 0; i < code.length; i += 2)
        int.parse(code.substring(i, i + 2), radix: 16),
    ];

    final input = BytesBuilder(copy: false)
      ..add(unsignedBigEndian(clientKey.modulus!))
      ..add(unsignedBigEndian(clientKey.publicExponent!))
      ..add(unsignedBigEndian(serverKey.modulus!))
      ..add(unsignedBigEndian(serverKey.publicExponent!))
      ..add(codeBytes.sublist(1));
    final hash = SHA256Digest().process(input.toBytes());

    if (hash.first != codeBytes.first) {
      throw _wrongCode;
    }
    return hash;
  }
}
