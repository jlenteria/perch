import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/tv_controller.dart';
import 'package:perch/platforms/vidaa/vidaa_controller.dart';

void main() {
  const device = TvDevice(
    name: 'DeVant',
    host: '127.0.0.1',
    platform: TvPlatform.vidaa,
  );
  late ServerSocket server;
  late VidaaController controller;
  late List<Socket> clients;
  late List<int> versions;

  setUp(() async {
    server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    controller = VidaaController(device, commandPort: server.port);
    clients = [];
    versions = [];
  });

  tearDown(() async {
    await controller.dispose();
    for (final client in clients) {
      client.destroy();
    }
    await server.close();
  });

  // Accept TCP like a discovery hit. A null code deliberately withholds
  // CONNACK so we exercise the actual MQTT timer and socket cleanup.
  void serve(List<int?> replies) {
    server.listen((socket) {
      final index = clients.length;
      clients.add(socket);
      final packet = <int>[];
      var answered = false;
      socket.listen((bytes) {
        if (answered) return;
        packet.addAll(bytes);
        if (packet.length < 2 || packet.length < 2 + packet[1]) return;
        answered = true;
        expect(packet[0], 0x10);
        versions.add(packet[4 + packet[3]]);
        final code = replies[index];
        if (code != null) socket.add([0x20, 2, 0, code]);
      });
    });
  }

  test('a responsive TV connects on the first attempt', () async {
    serve([0]);
    await controller.connect();
    expect(controller.status.value, ConnectionStatus.connected);
    expect(versions, [4]);
  });

  test('a silent first handshake recovers on a fresh connection', () async {
    serve([null, 0]);
    await controller.connect().timeout(const Duration(seconds: 7));
    expect(controller.isConnected, isTrue);
    expect(versions, [4, 4]);
  });

  test('switches to MQTT 3.1 when the TV rejects 3.1.1', () async {
    serve([1, 0]);
    await controller.connect();
    expect(controller.isConnected, isTrue);
    expect(versions, [4, 3]);
  });

  test('a refusal is reported without a second login', () async {
    serve([5]);
    await controller.connect();
    expect(controller.status.value, ConnectionStatus.failed);
    expect(controller.error?.title, 'Remote access refused');
    expect(clients, hasLength(1));
  });

  test(
    'a silent TV leaves Connecting and a manual retry can succeed',
    () async {
      serve([null, null, 0]);
      await controller.connect().timeout(const Duration(seconds: 12));
      expect(controller.status.value, ConnectionStatus.failed);
      expect(controller.error, isNotNull);
      expect(clients, hasLength(2));
      await controller.connect();
      expect(controller.isConnected, isTrue);
      expect(controller.error, isNull);
    },
  );
}
