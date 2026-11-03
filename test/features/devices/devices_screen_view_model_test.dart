import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/app_info.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/tv_controller.dart';
import 'package:perch/data/device_repository.dart';
import 'package:perch/discovery/network_scanner.dart';
import 'package:perch/features/devices/devices_screen_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeScanner extends NetworkScanner {
  _FakeScanner(this.results);

  final List<TvDevice> results;

  @override
  Future<List<TvDevice>> scan({
    void Function(TvDevice device)? onFound,
    void Function(double progress)? onProgress,
  }) async {
    for (final device in results) {
      onFound?.call(device);
    }
    onProgress?.call(1);
    return results;
  }

  @override
  Future<TvDevice?> identify(String host) async =>
      results.where((d) => d.host == host).firstOrNull;
}

void main() {
  const vidaa = TvDevice(
    name: 'DeVant',
    host: '192.168.1.11',
    platform: TvPlatform.vidaa,
  );
  const googleTv = TvDevice(
    name: 'Sony',
    host: '192.168.1.30',
    platform: TvPlatform.androidTv,
  );

  late DevicesScreenViewModel controller;

  DevicesScreenViewModel create(List<TvDevice> scanResults) =>
      DevicesScreenViewModel(
        repository: DeviceRepository(),
        scannerFactory: () => _FakeScanner(scanResults),
        localAddress: () async => '192.168.1.42',
        appInfo: () async => const AppInfo(version: '1.0.0', buildNumber: '1'),
      );

  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => controller.dispose());

  test('scan reports discovered TVs that are not saved yet', () async {
    controller = create([vidaa, googleTv]);
    await controller.load();
    await controller.save(vidaa);

    final outcome = await controller.scan();

    expect(outcome, ScanOutcome.found);
    expect(controller.newDevices, [googleTv]);
    expect(controller.isScanning, isFalse);
  });

  test('reports the scanned range, version and last scan time', () async {
    controller = create([]);
    expect(controller.lastScanAt, isNull);

    await controller.load();
    await pumpEventQueue();
    expect(controller.scanRange, '192.168.1.0/24');
    expect(controller.appVersion, '1.0.0');

    await controller.scan();
    expect(controller.lastScanAt, isNotNull);
  });

  test('scan reports when nothing was found', () async {
    controller = create([]);
    await controller.load();

    expect(await controller.scan(), ScanOutcome.nothingFound);
  });

  test('rename ignores blank names', () async {
    controller = create([]);
    await controller.load();
    await controller.save(vidaa);

    await controller.rename(vidaa, '   ');
    expect(controller.savedDevices.single.name, 'DeVant');

    await controller.rename(vidaa, 'Living room');
    expect(controller.savedDevices.single.name, 'Living room');
  });

  test('detect delegates to the scanner', () async {
    controller = create([googleTv]);
    expect(await controller.detect('192.168.1.30'), googleTv);
    expect(await controller.detect('192.168.1.99'), isNull);
  });

  test('forgetting all TVs empties the library and the scan results', () async {
    controller = create([googleTv]);
    await controller.load();
    await controller.save(vidaa);
    await controller.scan();
    controller.reportStatus(vidaa, ConnectionStatus.connected);
    expect(controller.newDevices, [googleTv]);

    await controller.forgetAll();

    expect(controller.savedDevices, isEmpty);
    expect(controller.newDevices, isEmpty);
    expect(controller.statusFor(vidaa), isNull);
    expect(await DeviceRepository().loadAll(), isEmpty);
  });

  test('remembers the status a remote session left a TV in', () async {
    controller = create([]);
    await controller.load();
    await controller.save(vidaa);

    expect(controller.statusFor(vidaa), isNull, reason: 'never opened');

    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.reportStatus(vidaa, ConnectionStatus.connected);
    expect(controller.statusFor(vidaa), ConnectionStatus.connected);
    expect(notifications, 1);

    controller.reportStatus(vidaa, ConnectionStatus.connected);
    expect(notifications, 1, reason: 'the same status is not announced twice');

    await controller.remove(vidaa);
    expect(controller.statusFor(vidaa), isNull);
  });
}
