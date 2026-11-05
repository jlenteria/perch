import 'dart:async';
import 'dart:io';

import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/tv_controller.dart';

/// Smart TVs running the EShareServer receiver, common on CVTE-built sets
/// sold under Haier and generic "SMART TV" names.
///
/// EShare keeps a plain-text TCP command channel on port 8121. Every command
/// is a name and its arguments, one per line, ended by a blank line. Keys are
/// Android key codes. The TV never answers, so a heartbeat keeps the session
/// open and a dropped socket is the only failure signal.
class EShareController extends TvController {
  EShareController(super.device, {this.commandPort = port});

  static const port = 8121;

  /// Overridable so tests can point the controller at a local server.
  final int commandPort;
  static const _connectTimeout = Duration(seconds: 3);
  static const _heartbeatInterval = Duration(seconds: 3);

  /// Android `KeyEvent` codes.
  ///
  /// Power is KEYCODE_SLEEP: KEYCODE_POWER opens a settings menu on these
  /// boards instead of switching off. Standby also takes the TV off the
  /// network, so it can only be turned back on with its own remote.
  static const _keyCodes = {
    RemoteKey.power: 223,
    RemoteKey.input: 178,
    RemoteKey.up: 19,
    RemoteKey.down: 20,
    RemoteKey.left: 21,
    RemoteKey.right: 22,
    RemoteKey.ok: 23,
    RemoteKey.back: 4,
    RemoteKey.home: 3,
    RemoteKey.menu: 82,
    RemoteKey.exit: 4,
    RemoteKey.info: 165,
    RemoteKey.volumeUp: 24,
    RemoteKey.volumeDown: 25,
    RemoteKey.mute: 164,
    RemoteKey.channelUp: 166,
    RemoteKey.channelDown: 167,
    RemoteKey.num0: 7,
    RemoteKey.num1: 8,
    RemoteKey.num2: 9,
    RemoteKey.num3: 10,
    RemoteKey.num4: 11,
    RemoteKey.num5: 12,
    RemoteKey.num6: 13,
    RemoteKey.num7: 14,
    RemoteKey.num8: 15,
    RemoteKey.num9: 16,
  };

  /// Android package names. TV and phone builds of each app are both sent;
  /// the TV opens whichever is installed and ignores the other.
  static const _packages = {
    TvApp.netflix: ['com.netflix.ninja', 'com.netflix.mediaclient'],
    TvApp.youtube: [
      'com.google.android.youtube.tv',
      'com.google.android.youtube',
    ],
  };

  Socket? _socket;
  Timer? _heartbeat;

  /// Encodes one command frame.
  static String frame(String command, String argument) =>
      '$command\r\n$argument\r\n\r\n';

  @override
  bool supportsKey(RemoteKey key) => _keyCodes.containsKey(key);

  @override
  bool supportsApp(TvApp app) => _packages.containsKey(app);

  @override
  Future<void> openConnection() async {
    final socket = await Socket.connect(
      device.host,
      commandPort,
      timeout: _connectTimeout,
    );
    socket.setOption(SocketOption.tcpNoDelay, true);
    _socket = socket;
    socket.listen(
      (_) {},
      onError: (Object _) => _handleClosed(socket),
      onDone: () => _handleClosed(socket),
      cancelOnError: true,
    );
    _send(frame('sayHello', 'Perch'));
    _heartbeat = Timer.periodic(
      _heartbeatInterval,
      (_) => _send(frame('HeartBeat', 'live')),
    );
  }

  @override
  Future<void> transmit(RemoteKey key) async {
    final code = _keyCodes[key];
    if (code != null) await _sendAndFlush(frame('KEYEVENT', '$code'));
  }

  @override
  Future<void> launchApp(TvApp app) async {
    for (final package in _packages[app]!) {
      await _sendAndFlush(frame('STARTAPPEVNET', package));
    }
  }

  void _send(String data) => _socket?.write(data);

  Future<void> _sendAndFlush(String data) async {
    final socket = _socket;
    if (socket == null) throw const SocketException('Not connected');
    socket.write(data);
    await socket.flush();
  }

  void _handleClosed(Socket socket) {
    if (!identical(_socket, socket)) return;
    _heartbeat?.cancel();
    _heartbeat = null;
    _socket = null;
    socket.destroy();
    reportConnectionLost();
  }

  @override
  Future<void> closeConnection() async {
    _heartbeat?.cancel();
    _heartbeat = null;
    final socket = _socket;
    _socket = null;
    socket?.destroy();
  }
}
