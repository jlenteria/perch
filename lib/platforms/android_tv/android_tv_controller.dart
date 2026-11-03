import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/port_probe.dart';
import 'pairing_client.dart';
import 'remote_session.dart';
import 'security/client_identity.dart';

/// Android TV / Google TV (Sony, TCL, Xiaomi, Philips, Chromecast with
/// Google TV, ...) via the Android TV Remote Protocol v2.
///
/// The first connection pairs with a code shown on the TV; afterwards the TV
/// recognises this app's certificate and connects without prompting.
class AndroidTvController extends TvController {
  AndroidTvController(super.device);

  static const _pairedCredential = 'paired';

  // android.view.KeyEvent codes
  static const _keyCodes = {
    RemoteKey.power: 26,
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

  /// Links the apps register for, so the TV routes them like a tapped link.
  static const _appLinks = {
    TvApp.netflix: 'https://www.netflix.com/title',
    TvApp.youtube: 'https://www.youtube.com',
  };

  AndroidTvRemoteSession? _session;

  @override
  bool supportsKey(RemoteKey key) => _keyCodes.containsKey(key);

  @override
  bool supportsApp(TvApp app) => _appLinks.containsKey(app);

  @override
  Future<void> launchApp(TvApp app) async =>
      _session!.launchAppLink(_appLinks[app]!);

  @override
  Future<void> openConnection() async {
    // Distinguish "TV is off / unreachable" from "TV needs pairing".
    if (!await isPortOpen(
      device.host,
      AndroidTvRemoteSession.port,
      timeout: const Duration(seconds: 3),
    )) {
      throw TvUnreachableException(device.host);
    }

    final identity = await ClientIdentity.load();
    try {
      _session = await _openSession(identity);
      return;
    } on TvUnreachableException {
      rethrow;
    } on Exception {
      // Reachable but our certificate is not trusted: pair, then retry.
    }

    final codeProvider = pairingCodeProvider;
    if (codeProvider == null) {
      throw const TvPairingException(
        'This TV needs to be paired first. Tap Reconnect and enter the code '
        'shown on the TV.',
        title: 'Pairing needed',
      );
    }

    await AndroidTvPairingClient(host: device.host, identity: identity).pair(
      codeProvider: codeProvider,
      onCodeDisplayed: () => reportStatus(ConnectionStatus.pairing),
    );
    updateDevice(device.copyWith(credential: _pairedCredential));
    reportStatus(ConnectionStatus.connecting);

    _session = await _openSession(identity);
  }

  Future<AndroidTvRemoteSession> _openSession(ClientIdentity identity) =>
      AndroidTvRemoteSession.open(
        host: device.host,
        identity: identity,
        onClosed: reportConnectionLost,
      );

  @override
  Future<void> transmit(RemoteKey key) async {
    final code = _keyCodes[key];
    if (code != null) _session!.sendKeyCode(code);
  }

  @override
  Future<void> closeConnection() async {
    final session = _session;
    _session = null;
    await session?.close();
  }
}
