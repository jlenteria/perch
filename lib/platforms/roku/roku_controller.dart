import 'dart:io';

import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/http_text.dart';

/// Roku TVs and players via the External Control Protocol (HTTP, port 8060).
/// ECP is stateless, so "connecting" only verifies that the device responds.
class RokuController extends TvController {
  RokuController(super.device);

  static const port = 8060;
  static const _timeout = Duration(seconds: 3);

  static Uri deviceInfoUri(String host) =>
      Uri.http('$host:$port', '/query/device-info');

  static const _keyCodes = {
    RemoteKey.power: 'Power',
    RemoteKey.input: 'InputHDMI1',
    RemoteKey.up: 'Up',
    RemoteKey.down: 'Down',
    RemoteKey.left: 'Left',
    RemoteKey.right: 'Right',
    RemoteKey.ok: 'Select',
    RemoteKey.back: 'Back',
    RemoteKey.home: 'Home',
    RemoteKey.menu: 'Info',
    RemoteKey.exit: 'Home',
    RemoteKey.info: 'Info',
    RemoteKey.volumeUp: 'VolumeUp',
    RemoteKey.volumeDown: 'VolumeDown',
    RemoteKey.mute: 'VolumeMute',
    RemoteKey.channelUp: 'ChannelUp',
    RemoteKey.channelDown: 'ChannelDown',
    RemoteKey.num0: 'Lit_0',
    RemoteKey.num1: 'Lit_1',
    RemoteKey.num2: 'Lit_2',
    RemoteKey.num3: 'Lit_3',
    RemoteKey.num4: 'Lit_4',
    RemoteKey.num5: 'Lit_5',
    RemoteKey.num6: 'Lit_6',
    RemoteKey.num7: 'Lit_7',
    RemoteKey.num8: 'Lit_8',
    RemoteKey.num9: 'Lit_9',
  };

  /// Roku channel store IDs.
  static const _channelIds = {TvApp.netflix: '12', TvApp.youtube: '837'};

  HttpClient? _http;

  @override
  bool supportsKey(RemoteKey key) => _keyCodes.containsKey(key);

  @override
  bool supportsApp(TvApp app) => _channelIds.containsKey(app);

  @override
  Future<void> launchApp(TvApp app) => _post('/launch/${_channelIds[app]}');

  @override
  Future<void> openConnection() async {
    _http = HttpClient()..connectionTimeout = _timeout;
    await httpGetText(deviceInfoUri(device.host), timeout: _timeout);
  }

  @override
  Future<void> transmit(RemoteKey key) async {
    final code = _keyCodes[key];
    if (code != null) await _post('/keypress/$code');
  }

  /// [path] must already be URL-safe.
  Future<void> _post(String path) async {
    final request = await _http!.postUrl(
      Uri.parse('http://${device.host}:$port$path'),
    );
    request.contentLength = 0;
    final response = await request.close().timeout(_timeout);
    await response.drain<void>();
    // ECP answers 200 for keys and 200/204 for launches; a 404 on a launch
    // means the channel is not installed.
    if (response.statusCode == HttpStatus.notFound &&
        path.startsWith('/launch/')) {
      throw TvUnsupportedException(
        "This app isn't installed on ${device.name}. Add it from the Roku "
        'Channel Store, then try again.',
        title: 'App not installed',
      );
    }
    if (response.statusCode >= 300) {
      throw TvProtocolException(
        '${device.name} turned down that command. Try again, or restart the '
        'Roku if it keeps happening.',
        title: 'Command not accepted',
      );
    }
  }

  @override
  Future<void> closeConnection() async {
    _http?.close(force: true);
    _http = null;
  }
}
