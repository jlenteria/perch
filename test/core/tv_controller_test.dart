import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/core/models/remote_key.dart';
import 'package:perch/core/models/tv_app.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/models/tv_source.dart';
import 'package:perch/core/tv_controller.dart';

class _FakeController extends TvController {
  _FakeController({
    this.openError,
    this.unsupported = const {},
    this.apps = const {},
    this.launchError,
    this.openGate,
    this.reportsPairing = false,
    this.withSources = false,
    this.sourceError,
  }) : super(_device);

  static const _device = TvDevice(
    name: 'Test',
    host: '10.0.0.9',
    platform: TvPlatform.vidaa,
  );

  Object? openError;

  /// Buttons this fake TV cannot receive.
  final Set<RemoteKey> unsupported;

  /// Apps this fake TV can open.
  final Set<TvApp> apps;
  final Object? launchError;

  /// Holds an attempt open until the test completes it, so the status can be
  /// read while the attempt is still running.
  final Completer<void>? openGate;

  /// Whether the driver reports [ConnectionStatus.pairing] mid-attempt, as the
  /// real ones do.
  final bool reportsPairing;

  /// Whether this fake TV publishes an input list, as VIDAA does.
  final bool withSources;
  final Object? sourceError;

  int openCount = 0;
  int closeCount = 0;
  int sourceFetches = 0;
  final sent = <RemoteKey>[];
  final launched = <TvApp>[];
  final picked = <TvSource>[];

  static const _sources = [TvSource(id: 'hdmi1', name: 'HDMI 1')];

  @override
  bool supportsKey(RemoteKey key) => !unsupported.contains(key);

  @override
  bool supportsApp(TvApp app) => apps.contains(app);

  @override
  bool get supportsSources => withSources;

  @override
  Future<List<TvSource>> fetchSources() async {
    sourceFetches++;
    if (sourceError case final error?) throw error;
    return _sources;
  }

  @override
  Future<void> selectSource(TvSource source) async {
    if (sourceError case final error?) throw error;
    picked.add(source);
  }

  @override
  Future<void> launchApp(TvApp app) async {
    if (launchError case final error?) throw error;
    launched.add(app);
  }

  @override
  Future<void> openConnection() async {
    openCount++;
    if (reportsPairing) reportStatus(ConnectionStatus.pairing);
    if (openGate case final gate?) await gate.future;
    await Future<void>.delayed(Duration.zero);
    if (openError case final error?) throw error;
  }

  @override
  Future<void> transmit(RemoteKey key) async => sent.add(key);

  @override
  Future<void> closeConnection() async => closeCount++;
}

void main() {
  test('connects once when connect is called concurrently', () async {
    final controller = _FakeController();
    await Future.wait([
      controller.connect(),
      controller.connect(),
      controller.connect(),
    ]);

    expect(controller.openCount, 1);
    expect(controller.status.value, ConnectionStatus.connected);
  });

  test('sendKey connects lazily and transmits', () async {
    final controller = _FakeController();
    await controller.sendKey(RemoteKey.volumeUp);

    expect(controller.isConnected, isTrue);
    expect(controller.sent, [RemoteKey.volumeUp]);
  });

  test('maps socket errors to TvUnreachableException', () async {
    final controller = _FakeController(
      openError: const SocketException('refused'),
    );
    await controller.connect();

    expect(controller.status.value, ConnectionStatus.failed);
    expect(controller.error, isA<TvUnreachableException>());
    expect(
      controller.closeCount,
      1,
      reason: 'resources are released after a failed connect',
    );
  });

  test('sendKey rethrows the connection error', () async {
    final controller = _FakeController(
      openError: const TvPairingException('denied'),
    );

    await expectLater(
      controller.sendKey(RemoteKey.ok),
      throwsA(isA<TvPairingException>()),
    );
  });

  test('wraps unknown errors in TvProtocolException', () async {
    final controller = _FakeController(openError: StateError('boom'));
    await controller.connect();

    expect(controller.error, isA<TvProtocolException>());
    expect(
      controller.error!.message,
      isNot(contains('StateError')),
      reason: 'raw errors are logged, not shown',
    );
    expect(controller.error!.title, isNotEmpty);
  });

  test('an unsupported button never touches the connection', () async {
    final controller = _FakeController(unsupported: {RemoteKey.menu});

    await expectLater(
      controller.sendKey(RemoteKey.menu),
      throwsA(isA<TvUnsupportedException>()),
    );

    expect(controller.openCount, 0, reason: 'no connect for a dead button');
    expect(controller.closeCount, 0, reason: 'a session stays open');
    expect(controller.status.value, ConnectionStatus.disconnected);
    expect(controller.sent, isEmpty);
  });

  test('an unsupported button says which one, on which TV', () async {
    final controller = _FakeController(unsupported: {RemoteKey.input});

    await expectLater(
      controller.sendKey(RemoteKey.input),
      throwsA(
        isA<TvUnsupportedException>().having(
          (e) => e.message,
          'message',
          allOf(contains('Test'), contains('Source'), contains('VIDAA TV')),
        ),
      ),
    );
  });

  test('supported buttons are unaffected by the guard', () async {
    final controller = _FakeController(unsupported: {RemoteKey.menu});
    await controller.sendKey(RemoteKey.ok);

    expect(controller.sent, [RemoteKey.ok]);
  });

  test('opening apps is opt-in and never touches the connection', () async {
    final controller = _FakeController();

    expect(controller.supportsApp(TvApp.netflix), isFalse);
    await expectLater(
      controller.openApp(TvApp.netflix),
      throwsA(
        isA<TvUnsupportedException>().having(
          (e) => e.message,
          'message',
          contains('Netflix'),
        ),
      ),
    );
    expect(controller.openCount, 0);
  });

  test('a supported app is launched over the session', () async {
    final controller = _FakeController(apps: {TvApp.youtube});
    await controller.openApp(TvApp.youtube);

    expect(controller.launched, [TvApp.youtube]);
    expect(controller.isConnected, isTrue);
  });

  test('an app missing on the TV keeps the session open', () async {
    final controller = _FakeController(
      apps: {TvApp.netflix},
      launchError: const TvUnsupportedException('Netflix is not installed'),
    );

    await expectLater(
      controller.openApp(TvApp.netflix),
      throwsA(isA<TvUnsupportedException>()),
    );
    expect(controller.isConnected, isTrue);
    expect(controller.closeCount, 0);
  });

  test('a failed launch closes the transport like a failed key', () async {
    final controller = _FakeController(
      apps: {TvApp.netflix},
      launchError: const SocketException('reset'),
    );

    await expectLater(
      controller.openApp(TvApp.netflix),
      throwsA(isA<TvUnreachableException>()),
    );
    expect(controller.status.value, ConnectionStatus.failed);
    expect(controller.closeCount, 1);
  });

  test('listing inputs is opt-in', () async {
    final controller = _FakeController();
    const source = TvSource(id: '1', name: 'HDMI 1');

    expect(controller.supportsSources, isFalse);
    await expectLater(
      controller.getSources(),
      throwsA(isA<TvUnsupportedException>()),
    );
    await expectLater(
      controller.chooseSource(source),
      throwsA(isA<TvUnsupportedException>()),
    );
    expect(
      controller.openCount,
      0,
      reason: 'a TV that shares no list is told so without opening a socket',
    );
  });

  test('reading inputs connects lazily', () async {
    final controller = _FakeController(withSources: true);

    expect(await controller.getSources(), _FakeController._sources);

    expect(controller.isConnected, isTrue);
    expect(controller.sourceFetches, 1);
  });

  test('switching input connects lazily', () async {
    final controller = _FakeController(withSources: true);
    const source = TvSource(id: 'hdmi2', name: 'HDMI 2');

    await controller.chooseSource(source);

    expect(controller.isConnected, isTrue);
    expect(controller.picked, [source]);
  });

  test(
    'a failed source read closes the session like any other command',
    () async {
      final controller = _FakeController(
        withSources: true,
        sourceError: const SocketException('reset'),
      );

      await expectLater(
        controller.getSources(),
        throwsA(isA<TvUnreachableException>()),
      );
      expect(controller.status.value, ConnectionStatus.failed);
      expect(
        controller.closeCount,
        1,
        reason: 'the next read starts from a fresh session',
      );
    },
  );

  test('the first attempt is a connect, not a retry', () async {
    final gate = Completer<void>();
    final controller = _FakeController(openGate: gate);

    final attempt = controller.connect();
    expect(controller.isConnecting, isTrue);
    expect(
      controller.isRetrying,
      isFalse,
      reason: "the session's first handshake has nothing to retry",
    );

    gate.complete();
    await attempt;
    expect(controller.isRetrying, isFalse);
  });

  test('a second attempt is a retry while it runs', () async {
    final controller = _FakeController(
      openError: const SocketException('refused'),
    );
    await controller.connect();
    expect(controller.status.value, ConnectionStatus.failed);

    // connect() marks itself as running before its first await, so the state is
    // readable without holding the attempt open.
    final attempt = controller.connect();
    expect(controller.isRetrying, isTrue);
    expect(controller.isConnecting, isTrue);

    await attempt;
    expect(
      controller.isRetrying,
      isFalse,
      reason: 'a settled attempt is not an indicator any more',
    );
  });

  test('a key press that re-opens a dropped link is a retry', () async {
    final controller = _FakeController();
    await controller.sendKey(RemoteKey.power);
    await controller.disconnect();

    final press = controller.sendKey(RemoteKey.power);
    expect(
      controller.isRetrying,
      isTrue,
      reason: 'the lazy connect in _perform is a re-attempt',
    );
    await press;
  });

  test('a pairing prompt outranks the retry wording', () async {
    final gate = Completer<void>();
    final controller = _FakeController(openGate: gate, reportsPairing: true);
    final first = controller.connect();
    gate.complete();
    await first;

    await controller.disconnect();
    final second = controller.connect();
    expect(controller.status.value, ConnectionStatus.pairing);
    expect(
      controller.isRetrying,
      isFalse,
      reason: 'pairing tells the user what to do; retrying does not',
    );
    await second;
  });

  test(
    'the failure being retried stays visible until an attempt works',
    () async {
      final controller = _FakeController(
        openError: const SocketException('refused'),
      );
      await controller.connect();
      final failure = controller.error;
      expect(failure, isA<TvUnreachableException>());

      final attempt = controller.connect();
      expect(
        controller.error,
        same(failure),
        reason: 'the retry banner quotes the failure it is retrying',
      );
      await attempt;

      controller.openError = null;
      await controller.connect();
      expect(controller.isConnected, isTrue);
      expect(controller.error, isNull);
    },
  );
}
