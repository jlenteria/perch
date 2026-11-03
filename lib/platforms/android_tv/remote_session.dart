import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/errors/tv_exception.dart';
import 'protocol/messages.dart';
import 'protocol/protobuf.dart';
import 'security/client_identity.dart';

/// An authenticated command channel on port 6466.
///
/// The TV opens with `configure`, we answer, it sends `set_active`, we answer
/// and the session is ready. Pings must be answered to keep it alive.
class AndroidTvRemoteSession {
  AndroidTvRemoteSession._(this._socket);

  static const port = 6466;
  static const _readyTimeout = Duration(seconds: 8);

  static const _sessionClosed = TvProtocolException(
    'The connection to the TV dropped. Try again.',
    title: 'Connection lost',
  );

  final SecureSocket _socket;
  bool _closed = false;

  /// Opens a session. Fails if the TV does not trust [identity] yet.
  static Future<AndroidTvRemoteSession> open({
    required String host,
    required ClientIdentity identity,
    VoidCallback? onClosed,
  }) async {
    final socket = await SecureSocket.connect(
      host,
      port,
      context: identity.createSecurityContext(),
      onBadCertificate: (_) => true,
      timeout: const Duration(seconds: 5),
    );
    final session = AndroidTvRemoteSession._(socket);
    final ready = Completer<void>();

    socket
        .expand(DelimitedFrameDecoder().add)
        .map(ProtoMessage.decode)
        .listen(
          (message) {
            if (message.has(RemoteMessages.fieldConfigure)) {
              socket.add(
                RemoteMessages.configure(model: 'Perch', vendor: 'Flutter'),
              );
            } else if (message.has(RemoteMessages.fieldSetActive)) {
              socket.add(RemoteMessages.setActive());
              if (!ready.isCompleted) ready.complete();
            } else if (message.has(RemoteMessages.fieldPingRequest)) {
              socket.add(
                RemoteMessages.pingResponse(
                  RemoteMessages.pingValueOf(message),
                ),
              );
            } else if (message.has(RemoteMessages.fieldError) &&
                !ready.isCompleted) {
              ready.completeError(
                const TvProtocolException(
                  'The TV rejected the remote session. Tap Reconnect to try '
                  'again.',
                  title: 'Session rejected',
                ),
              );
            }
          },
          onError: (Object error) {
            if (!ready.isCompleted) ready.completeError(error);
          },
          onDone: () {
            if (!ready.isCompleted) {
              ready.completeError(
                const TvPairingException(
                  'The TV closed the connection before it was ready. Tap '
                  'Reconnect to pair again.',
                  title: 'Connection closed',
                ),
              );
            }
            if (!session._closed) onClosed?.call();
          },
          cancelOnError: true,
        );

    try {
      await ready.future.timeout(_readyTimeout);
    } catch (_) {
      await session.close();
      rethrow;
    }
    return session;
  }

  void sendKeyCode(int androidKeyCode) {
    if (_closed) throw _sessionClosed;
    _socket.add(RemoteMessages.keyPress(androidKeyCode));
  }

  void launchAppLink(String appLink) {
    if (_closed) throw _sessionClosed;
    _socket.add(RemoteMessages.appLinkLaunch(appLink));
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _socket.destroy();
  }
}
