import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/tv_web_socket.dart';

/// Samsung Tizen TVs (2016+) via the remote-control WebSocket channel.
///
/// Port 8002 (TLS) is preferred and issues a token after the user accepts
/// the prompt on the TV; port 8001 (plain) is the fallback for older models.
class SamsungController extends TvController {
  SamsungController(super.device);

  static const securePort = 8002;
  static const plainPort = 8001;
  static const ports = [securePort, plainPort];

  static const _appName = 'Perch';
  static const _approvalHintDelay = Duration(seconds: 2);
  static const _approvalTimeout = Duration(seconds: 30);

  static const _keyCodes = {
    RemoteKey.power: 'KEY_POWER',
    RemoteKey.input: 'KEY_SOURCE',
    RemoteKey.up: 'KEY_UP',
    RemoteKey.down: 'KEY_DOWN',
    RemoteKey.left: 'KEY_LEFT',
    RemoteKey.right: 'KEY_RIGHT',
    RemoteKey.ok: 'KEY_ENTER',
    RemoteKey.back: 'KEY_RETURN',
    RemoteKey.home: 'KEY_HOME',
    RemoteKey.menu: 'KEY_MENU',
    RemoteKey.exit: 'KEY_EXIT',
    RemoteKey.info: 'KEY_INFO',
    RemoteKey.volumeUp: 'KEY_VOLUP',
    RemoteKey.volumeDown: 'KEY_VOLDOWN',
    RemoteKey.mute: 'KEY_MUTE',
    RemoteKey.channelUp: 'KEY_CHUP',
    RemoteKey.channelDown: 'KEY_CHDOWN',
    RemoteKey.num0: 'KEY_0',
    RemoteKey.num1: 'KEY_1',
    RemoteKey.num2: 'KEY_2',
    RemoteKey.num3: 'KEY_3',
    RemoteKey.num4: 'KEY_4',
    RemoteKey.num5: 'KEY_5',
    RemoteKey.num6: 'KEY_6',
    RemoteKey.num7: 'KEY_7',
    RemoteKey.num8: 'KEY_8',
    RemoteKey.num9: 'KEY_9',
  };

  /// Tizen app IDs. Netflix changed ID on 2019+ firmware; both are sent and
  /// the TV opens whichever is installed, ignoring the other.
  static const _appIds = {
    TvApp.netflix: ['3201907018807', '11101200001'],
    TvApp.youtube: ['111299001912'],
  };

  WebSocket? _socket;

  @override
  bool supportsKey(RemoteKey key) => _keyCodes.containsKey(key);

  @override
  bool supportsApp(TvApp app) => _appIds.containsKey(app);

  @override
  Future<void> launchApp(TvApp app) async {
    for (final appId in _appIds[app]!) {
      _socket!.add(
        jsonEncode({
          'method': 'ms.channel.emit',
          'params': {
            'event': 'ed.apps.launch',
            'to': 'host',
            'data': {'appId': appId, 'action_type': 'DEEP_LINK'},
          },
        }),
      );
    }
  }

  Uri _channelUri(int port) => Uri(
    scheme: port == securePort ? 'wss' : 'ws',
    host: device.host,
    port: port,
    path: '/api/v2/channels/samsung.remote.control',
    queryParameters: {
      'name': base64.encode(utf8.encode(_appName)),
      if (device.credential != null) 'token': device.credential,
    },
  );

  @override
  Future<void> openConnection() async {
    Object? lastError;
    for (final port in ports) {
      try {
        await _openChannel(port);
        return;
      } on TvPairingException {
        rethrow;
      } catch (e) {
        lastError = e;
        await closeConnection();
      }
    }
    throw lastError ?? TvUnreachableException(device.host);
  }

  Future<void> _openChannel(int port) async {
    final socket = await connectTvWebSocket(_channelUri(port));
    _socket = socket;
    final authorised = Completer<void>();

    // First-time connections wait for the user to press "Allow" on the TV.
    final approvalHint = Timer(
      _approvalHintDelay,
      () => reportStatus(ConnectionStatus.pairing),
    );

    socket.listen(
      (data) {
        if (data is! String) return;
        final message = jsonDecode(data) as Map<String, dynamic>;
        switch (message['event']) {
          case 'ms.channel.connect':
            final token = (message['data'] as Map<String, dynamic>?)?['token'];
            if (token is String) {
              updateDevice(device.copyWith(credential: token));
            }
            if (!authorised.isCompleted) authorised.complete();
          case 'ms.channel.unauthorized':
            if (!authorised.isCompleted) {
              authorised.completeError(
                const TvPairingException(
                  'The TV blocked Perch. To allow it, open Settings > General > '
                  'External Device Manager > Device Connection Manager on the '
                  'TV.',
                  title: 'Access denied on the TV',
                ),
              );
            }
        }
      },
      onError: (Object e) {
        if (!authorised.isCompleted) authorised.completeError(e);
      },
      onDone: () {
        if (!authorised.isCompleted) {
          authorised.completeError(
            const TvProtocolException(
              'The TV closed the connection. It may have gone to standby.',
              title: 'Connection lost',
            ),
          );
        }
        if (identical(_socket, socket)) reportConnectionLost();
      },
      cancelOnError: true,
    );

    try {
      await authorised.future.timeout(_approvalTimeout);
    } on TimeoutException {
      throw const TvPairingException(
        'Nobody answered the prompt on the TV. Choose Allow when the TV asks, '
        'then reconnect.',
        title: 'Waiting for approval',
      );
    } finally {
      approvalHint.cancel();
    }
  }

  @override
  Future<void> transmit(RemoteKey key) async {
    final code = _keyCodes[key];
    if (code == null) return;
    _sendRemoteControl({
      'Cmd': 'Click',
      'DataOfCmd': code,
      'Option': 'false',
      'TypeOfRemote': 'SendRemoteKey',
    });
  }

  void _sendRemoteControl(Map<String, String> params) {
    _socket!.add(jsonEncode({'method': 'ms.remote.control', 'params': params}));
  }

  @override
  Future<void> closeConnection() async {
    final socket = _socket;
    _socket = null;
    await socket?.close();
  }
}
