import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/tv_web_socket.dart';

/// LG webOS TVs via SSAP over WebSocket (3001 TLS, 3000 plain).
///
/// After registration the TV issues a client key (persisted as the device
/// credential). Buttons are sent through a separate pointer input socket.
class LgController extends TvController {
  LgController(super.device);

  static const securePort = 3001;
  static const plainPort = 3000;
  static const ports = [securePort, plainPort];

  static const _registerId = 'register_0';
  static const _pairingTimeout = Duration(seconds: 60);
  static const _requestTimeout = Duration(seconds: 5);

  static const _powerOffUri = 'ssap://system/turnOff';
  static const _launchUri = 'ssap://system.launcher/launch';

  /// webOS app IDs.
  static const _appIds = {
    TvApp.netflix: 'netflix',
    TvApp.youtube: 'youtube.leanback.v4',
  };
  static const _pointerSocketUri =
      'ssap://com.webos.service.networkinput/getPointerInputSocket';

  static const _buttons = {
    RemoteKey.input: 'INPUT_HUB',
    RemoteKey.up: 'UP',
    RemoteKey.down: 'DOWN',
    RemoteKey.left: 'LEFT',
    RemoteKey.right: 'RIGHT',
    RemoteKey.ok: 'ENTER',
    RemoteKey.back: 'BACK',
    RemoteKey.home: 'HOME',
    RemoteKey.menu: 'MENU',
    RemoteKey.exit: 'EXIT',
    RemoteKey.info: 'INFO',
    RemoteKey.volumeUp: 'VOLUMEUP',
    RemoteKey.volumeDown: 'VOLUMEDOWN',
    RemoteKey.mute: 'MUTE',
    RemoteKey.channelUp: 'CHANNELUP',
    RemoteKey.channelDown: 'CHANNELDOWN',
    RemoteKey.num0: '0',
    RemoteKey.num1: '1',
    RemoteKey.num2: '2',
    RemoteKey.num3: '3',
    RemoteKey.num4: '4',
    RemoteKey.num5: '5',
    RemoteKey.num6: '6',
    RemoteKey.num7: '7',
    RemoteKey.num8: '8',
    RemoteKey.num9: '9',
  };

  static const _permissions = [
    'LAUNCH',
    'CONTROL_AUDIO',
    'CONTROL_DISPLAY',
    'CONTROL_INPUT_JOYSTICK',
    'CONTROL_INPUT_MEDIA_PLAYBACK',
    'CONTROL_INPUT_TV',
    'CONTROL_INPUT_TEXT',
    'CONTROL_MOUSE_AND_KEYBOARD',
    'CONTROL_POWER',
    'READ_INSTALLED_APPS',
    'READ_INPUT_DEVICE_LIST',
    'READ_TV_CHANNEL_LIST',
    'READ_CURRENT_CHANNEL',
  ];

  WebSocket? _control;
  WebSocket? _pointer;
  Completer<void>? _registration;
  final _pendingRequests = <String, Completer<Map<String, dynamic>>>{};
  var _nextRequestId = 0;

  // Power is a service call rather than a button, so it is not in [_buttons].
  @override
  bool supportsKey(RemoteKey key) =>
      key == RemoteKey.power || _buttons.containsKey(key);

  @override
  bool supportsApp(TvApp app) => _appIds.containsKey(app);

  @override
  Future<void> launchApp(TvApp app) async {
    await _request(_launchUri, payload: {'id': _appIds[app]});
  }

  @override
  Future<void> openConnection() async {
    Object? lastError;
    for (final port in ports) {
      try {
        await _openControl(port);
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

  Future<void> _openControl(int port) async {
    final scheme = port == securePort ? 'wss' : 'ws';
    final socket = await connectTvWebSocket(
      Uri.parse('$scheme://${device.host}:$port'),
    );
    _control = socket;
    final registration = _registration = Completer<void>();

    socket.listen(
      _handleMessage,
      onError: (Object e) {
        if (!registration.isCompleted) registration.completeError(e);
      },
      onDone: () {
        if (!registration.isCompleted) {
          registration.completeError(
            const TvProtocolException(
              'The TV closed the connection. It may have gone to standby.',
              title: 'Connection lost',
            ),
          );
        }
        _failPendingRequests();
        if (identical(_control, socket)) reportConnectionLost();
      },
      cancelOnError: true,
    );

    socket.add(
      jsonEncode({
        'type': 'register',
        'id': _registerId,
        'payload': {
          'forcePairing': false,
          'pairingType': 'PROMPT',
          'client-key': ?device.credential,
          'manifest': {
            'manifestVersion': 1,
            'appVersion': '1.0',
            'permissions': _permissions,
          },
        },
      }),
    );

    await registration.future.timeout(
      _pairingTimeout,
      onTimeout: () => throw const TvPairingException(
        'Nobody answered the prompt on the TV. Choose Accept when the TV asks, '
        'then reconnect.',
        title: 'Waiting for approval',
      ),
    );

    final response = await _request(_pointerSocketUri);
    final socketPath = response['socketPath'];
    if (socketPath is! String) {
      throw const TvProtocolException(
        "The TV didn't open its remote-control channel. Restart the TV and "
        'try again.',
        title: 'Remote channel unavailable',
      );
    }
    _pointer = await connectTvWebSocket(Uri.parse(socketPath));
  }

  void _handleMessage(dynamic data) {
    if (data is! String) return;
    final message = jsonDecode(data) as Map<String, dynamic>;
    final id = message['id'] as String?;
    final type = message['type'] as String?;
    final payload = (message['payload'] as Map<String, dynamic>?) ?? const {};

    if (id == _registerId) {
      _handleRegistration(type, payload, message['error']);
      return;
    }

    final pending = _pendingRequests.remove(id);
    if (pending == null) return;
    if (type == 'error') {
      pending.completeError(
        const TvProtocolException(
          'The TV turned down the request. Try again in a moment.',
          title: 'Request declined',
        ),
      );
    } else {
      pending.complete(payload);
    }
  }

  void _handleRegistration(
    String? type,
    Map<String, dynamic> payload,
    Object? error,
  ) {
    final registration = _registration;
    switch (type) {
      case 'response' when payload['pairingType'] == 'PROMPT':
        reportStatus(ConnectionStatus.pairing);
      case 'registered':
        final key = payload['client-key'];
        if (key is String) updateDevice(device.copyWith(credential: key));
        if (registration != null && !registration.isCompleted) {
          registration.complete();
        }
      case 'error':
        if (registration != null && !registration.isCompleted) {
          registration.completeError(
            const TvPairingException(
              'The connection request was declined on the TV. Reconnect and '
              'choose Accept when the TV asks.',
              title: 'Declined on the TV',
            ),
          );
        }
    }
  }

  Future<Map<String, dynamic>> _request(
    String uri, {
    Map<String, Object?>? payload,
  }) {
    final socket = _control;
    if (socket == null) {
      return Future.error(
        const TvProtocolException(
          'The connection to the TV dropped. Try again.',
          title: 'Connection lost',
        ),
      );
    }

    final id = 'request_${_nextRequestId++}';
    final completer = _pendingRequests[id] = Completer<Map<String, dynamic>>();
    socket.add(
      jsonEncode({
        'type': 'request',
        'id': id,
        'uri': uri,
        'payload': ?payload,
      }),
    );

    return completer.future.timeout(
      _requestTimeout,
      onTimeout: () {
        _pendingRequests.remove(id);
        throw const TvProtocolException(
          "The TV didn't answer in time. Check that it's still on, then try "
          'again.',
          title: 'No answer from the TV',
        );
      },
    );
  }

  void _failPendingRequests() {
    for (final pending in _pendingRequests.values) {
      pending.completeError(
        const TvProtocolException(
          'The connection to the TV dropped. Try again.',
          title: 'Connection lost',
        ),
      );
    }
    _pendingRequests.clear();
  }

  @override
  Future<void> transmit(RemoteKey key) async {
    if (key == RemoteKey.power) {
      await _request(_powerOffUri);
      return;
    }
    final button = _buttons[key];
    if (button == null) return;
    _pointer!.add('type:button\nname:$button\n\n');
  }

  @override
  Future<void> closeConnection() async {
    final control = _control;
    final pointer = _pointer;
    _control = null;
    _pointer = null;
    _failPendingRequests();
    await pointer?.close();
    await control?.close();
  }
}
