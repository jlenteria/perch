import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/models/tv_source.dart';
import '../../core/tv_controller.dart';

/// Hisense VIDAA TVs and VIDAA-based brands such as DeVant.
///
/// The TV runs an MQTT broker on port 36669 with fixed credentials. Older
/// firmware (VIDAA U2/U3) accepts plain MQTT; newer firmware that requires
/// TLS client certificates is not supported yet.
///
/// Switching inputs is a service exchange rather than a key: the TV answers a
/// `sourcelist` request on its mobile topic and applies `changesource` without
/// replying, so this driver is the one that reads back.
class VidaaController extends TvController {
  VidaaController(super.device, {this.commandPort = port});

  final int commandPort;

  static const port = 36669;

  static const _username = 'hisenseservice';
  static const _password = 'multimqttservice';
  static const _remoteId = 'XX:XX:XX:XX:XX:XA';
  static const _uiService = '/remoteapp/tv/ui_service/$_remoteId\$normal';
  static const _sendKeyTopic =
      '/remoteapp/tv/remote_service/$_remoteId\$normal/actions/sendkey';

  /// Replies arrive on a topic containing this app's session token, which the
  /// broker assigns, so the subscription is broad and answers are matched by
  /// the action they belong to.
  static const _replyFilter = '/remoteapp/mobile/#';
  static const _replyMarker = '/ui_service/data/';
  static const _requestTimeout = Duration(seconds: 5);

  static const _keyCodes = {
    RemoteKey.power: 'KEY_POWER',
    RemoteKey.up: 'KEY_UP',
    RemoteKey.down: 'KEY_DOWN',
    RemoteKey.left: 'KEY_LEFT',
    RemoteKey.right: 'KEY_RIGHT',
    RemoteKey.ok: 'KEY_OK',
    RemoteKey.back: 'KEY_RETURNS',
    RemoteKey.home: 'KEY_HOME',
    RemoteKey.menu: 'KEY_MENU',
    RemoteKey.exit: 'KEY_EXIT',
    RemoteKey.info: 'KEY_INFO',
    RemoteKey.volumeUp: 'KEY_VOLUMEUP',
    RemoteKey.volumeDown: 'KEY_VOLUMEDOWN',
    RemoteKey.mute: 'KEY_MUTE',
    RemoteKey.channelUp: 'KEY_CHANNELUP',
    RemoteKey.channelDown: 'KEY_CHANNELDOWN',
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

  /// `launchapp` payloads, as sent by Hisense's RemoteNOW app. `urlType` 37
  /// marks a built-in VIDAA app addressed by its short name.
  static const _apps = {
    TvApp.netflix: {
      'name': 'Netflix',
      'urlType': 37,
      'storeType': 0,
      'url': 'netflix',
    },
    TvApp.youtube: {
      'name': 'YouTube',
      'urlType': 37,
      'storeType': 0,
      'url': 'youtube',
    },
  };

  static const _connectionLost = TvProtocolException(
    'The connection to the TV dropped. It may have gone to standby. Try again.',
    title: 'Connection lost',
  );

  MqttServerClient? _client;

  // Owned by the session: closeConnection cancels it, not openConnection.
  // ignore: cancel_subscriptions
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _updates;

  /// One request is outstanding per action; the picker is modal, so two
  /// `sourcelist` replies can never be confused for each other.
  final _pending = <String, Completer<String>>{};

  @override
  bool supportsKey(RemoteKey key) => _keyCodes.containsKey(key);

  @override
  bool get supportsSources => true;

  @override
  bool supportsApp(TvApp app) => _apps.containsKey(app);

  /// Like `changesource`, the TV opens the app without replying.
  @override
  Future<void> launchApp(TvApp app) async {
    _publishAction('launchapp', jsonEncode(_apps[app]));
  }

  @override
  Future<void> openConnection() async {
    // A discovery socket may have just closed. Give a busy TV one more
    // chance on a clean socket without stacking the library's own retries.
    final clientId = 'perch${Random().nextInt(1 << 32).toRadixString(16)}';
    var legacy = false;
    for (var attempt = 0; attempt < 2; attempt++) {
      final client =
          MqttServerClient.withPort(
              device.host,
              clientId,
              commandPort,
              maxConnectionAttempts: 1,
            )
            ..keepAlivePeriod = 30
            // These bound different waits: TCP establishment and MQTT CONNACK.
            ..connectionTimeout = 2000
            ..connectTimeoutPeriod = 3000;
      if (legacy) {
        client.setProtocolV31();
      } else {
        client.setProtocolV311();
      }
      _client = client;
      try {
        await client
            .connect(_username, _password)
            .timeout(const Duration(seconds: 5));
        if (!identical(_client, client)) throw _connectionLost;
        if (client.connectionStatus?.state == MqttConnectionState.connected) {
          client.onDisconnected = _handleDisconnected;
          client.subscribe(_replyFilter, MqttQos.atMostOnce);
          _updates = client.updates?.listen(_handleMessages);
          return;
        }
      } on SocketException {
        if (attempt == 1) rethrow;
      } on TimeoutException {
        if (attempt == 1) rethrow;
      } on NoConnectionException {
        // A rejected CONNECT also throws. Keep its return code below.
      }
      final code = client.connectionStatus?.returnCode;
      if (code == MqttConnectReturnCode.notAuthorized ||
          code == MqttConnectReturnCode.badUsernameOrPassword) {
        throw const TvProtocolException(
          'The TV refused network remote access. Check its mobile remote '
          'settings. Perch cannot pair with VIDAA models that require a client certificate.',
          title: 'Remote access refused',
        );
      }
      if (attempt == 1) {
        throw const TvProtocolException(
          'The VIDAA remote service did not accept the connection. Check '
          'that the TV is awake and allows mobile remotes, then tap Retry.',
          title: 'VIDAA connection failed',
        );
      }
      legacy = code == MqttConnectReturnCode.unacceptedProtocolVersion;
      if (!identical(_client, client)) throw _connectionLost;
      client.disconnect();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      // Leaving the remote during the backoff cancels the second attempt.
      if (!identical(_client, client)) throw _connectionLost;
    }
  }

  @override
  Future<void> transmit(RemoteKey key) async {
    final code = _keyCodes[key];
    if (code != null) _publish(_sendKeyTopic, code);
  }

  @override
  Future<List<TvSource>> fetchSources() async {
    final reply = await _request('sourcelist');
    final sources = TvSource.parse(reply);
    if (sources.isEmpty) {
      developer.log('No sources in reply: $reply', name: 'VidaaController');
    }
    return sources;
  }

  /// The TV changes input silently, so there is nothing to await here.
  @override
  Future<void> selectSource(TvSource source) async {
    _publishAction('changesource', jsonEncode({'sourceid': source.id}));
  }

  Future<String> _request(String action) {
    final client = _client;
    if (client == null) {
      return Future.error(_connectionLost);
    }
    if (_pending.containsKey(action)) {
      return Future.error(
        const TvProtocolException(
          'Still waiting for the TV to answer the last request. Give it a '
          'moment, then try again.',
          title: 'TV is busy',
        ),
      );
    }

    final completer = _pending[action] = Completer<String>();
    _publishAction(action);

    return completer.future.timeout(
      _requestTimeout,
      onTimeout: () {
        // Drop the entry first: a late reply or a disconnect must not complete
        // a future nobody is waiting on any more.
        _pending.remove(action);
        throw const TvProtocolException(
          'The TV accepted the connection but its remote service did not '
          'answer. Restarting the TV usually brings that service back.',
          title: 'TV not answering',
        );
      },
    );
  }

  void _publishAction(String action, [String payload = '']) =>
      _publish('$_uiService/actions/$action', payload);

  void _publish(String topic, String payload) {
    final builder = MqttClientPayloadBuilder()..addUTF8String(payload);
    _client!.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);
  }

  void _handleMessages(List<MqttReceivedMessage<MqttMessage>> received) {
    for (final message in received) {
      final action = _replyAction(message.topic);
      if (action == null) continue;
      final publish = message.payload;
      if (publish is! MqttPublishMessage) continue;
      final body = MqttPublishPayload.bytesToStringAsString(
        publish.payload.message,
      );
      // Some firmware acknowledges on the reply topic before sending the data;
      // an empty ack must not answer the request in its place.
      if (body.trim().isEmpty) continue;
      final pending = _pending.remove(action);
      if (pending == null || pending.isCompleted) continue;
      pending.complete(body);
    }
  }

  /// The trailing path segment of a reply topic is the action it answers.
  static String? _replyAction(String topic) {
    final index = topic.lastIndexOf(_replyMarker);
    if (index < 0) return null;
    final action = topic.substring(index + _replyMarker.length);
    return action.isEmpty ? null : action;
  }

  void _handleDisconnected() {
    _failPending();
    reportConnectionLost();
  }

  void _failPending() {
    for (final pending in _pending.values) {
      if (!pending.isCompleted) {
        pending.completeError(_connectionLost);
      }
    }
    _pending.clear();
  }

  @override
  Future<void> closeConnection() async {
    final client = _client;
    final updates = _updates;
    _client = null;
    _updates = null;
    _failPending();
    await updates?.cancel();
    if (client == null) return;
    client.onDisconnected = null;
    client.disconnect();
  }
}
