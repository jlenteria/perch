import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/remote_key.dart';
import 'package:perch/core/models/tv_app.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/tv_controller.dart';
import 'package:perch/platforms/eshare/eshare_controller.dart';
import 'package:perch/platforms/eshare/eshare_driver.dart';

void main() {
  const device = TvDevice(
    name: 'TV',
    host: '127.0.0.1',
    platform: TvPlatform.eshare,
  );

  group('EShareDriver.parseName', () {
    test('reads the name from the JavaScript-style reply', () {
      const body =
          "{status:'ok',action:'get_wifi_info',wifiName:'\"Home\"',"
          "mac:'C0:8A:CD:38:19:7E',deviceName:'EShare-7615',wifiap:'wifi'}";
      expect(EShareDriver.parseName(body), 'EShare-7615');
    });

    test('returns null when the reply has no name', () {
      expect(EShareDriver.parseName('FILE OR DIRECTORY NOT FOUND'), isNull);
      expect(EShareDriver.parseName("{deviceName:''}"), isNull);
    });
  });

  test('frames commands as lines ended by a blank line', () {
    expect(EShareController.frame('KEYEVENT', '22'), 'KEYEVENT\r\n22\r\n\r\n');
  });

  test('supports every remote key', () async {
    final controller = EShareController(device);
    for (final key in RemoteKey.values) {
      expect(controller.supportsKey(key), isTrue, reason: '$key');
    }
    await controller.dispose();
  });

  group('over a socket', () {
    late ServerSocket server;
    late StringBuffer received;
    late List<Socket> clients;

    setUp(() async {
      server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      received = StringBuffer();
      clients = [];
      server.listen((client) {
        clients.add(client);
        client.cast<List<int>>().transform(utf8.decoder).listen(received.write);
      });
    });

    tearDown(() async {
      for (final client in clients) {
        client.destroy();
      }
      await server.close();
    });

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 100));

    test('greets the TV, then sends Android key codes', () async {
      final controller = EShareController(device, commandPort: server.port);
      await controller.sendKey(RemoteKey.right);
      await controller.sendKey(RemoteKey.ok);
      await controller.sendKey(RemoteKey.num5);
      await settle();

      expect(
        received.toString(),
        'sayHello\r\nPerch\r\n\r\n'
        'KEYEVENT\r\n22\r\n\r\n'
        'KEYEVENT\r\n23\r\n\r\n'
        'KEYEVENT\r\n12\r\n\r\n',
      );
      await controller.dispose();
    });

    test('sends Power as the sleep key', () async {
      final controller = EShareController(device, commandPort: server.port);
      await controller.sendKey(RemoteKey.power);
      await settle();

      expect(received.toString(), endsWith('KEYEVENT\r\n223\r\n\r\n'));
      await controller.dispose();
    });

    test('opens apps by package name', () async {
      final controller = EShareController(device, commandPort: server.port);
      await controller.openApp(TvApp.youtube);
      await settle();

      expect(
        received.toString(),
        endsWith(
          'STARTAPPEVNET\r\ncom.google.android.youtube.tv\r\n\r\n'
          'STARTAPPEVNET\r\ncom.google.android.youtube\r\n\r\n',
        ),
      );
      await controller.dispose();
    });

    test('reports the TV closing the channel', () async {
      final controller = EShareController(device, commandPort: server.port);
      await controller.connect();
      expect(controller.status.value, ConnectionStatus.connected);

      await settle();
      clients.single.destroy();
      await settle();

      expect(controller.status.value, ConnectionStatus.disconnected);
      await controller.dispose();
    });
  });
}
