import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/data/device_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DeviceRepository repository;

  const tv = TvDevice(
    name: 'Bedroom',
    host: '192.168.1.20',
    platform: TvPlatform.samsung,
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = DeviceRepository();
  });

  test('saves and loads devices', () async {
    await repository.save(tv);
    expect(await repository.loadAll(), [tv]);
  });

  test('replaces a device with the same host', () async {
    await repository.save(tv);
    await repository.save(tv.copyWith(name: 'Renamed'));

    final devices = await repository.loadAll();
    expect(devices.single.name, 'Renamed');
  });

  test('keeps the stored credential when re-saving without one', () async {
    await repository.save(tv.copyWith(credential: 'token-1'));
    await repository.save(tv.copyWith(name: 'Renamed'));

    expect((await repository.loadAll()).single.credential, 'token-1');
  });

  test('drops the credential when the platform changes', () async {
    await repository.save(tv.copyWith(credential: 'token-1'));
    await repository.save(
      const TvDevice(
        name: 'Bedroom',
        host: '192.168.1.20',
        platform: TvPlatform.lg,
      ),
    );

    expect((await repository.loadAll()).single.credential, isNull);
  });

  test('removes devices', () async {
    await repository.save(tv);
    await repository.remove(tv);
    expect(await repository.loadAll(), isEmpty);
  });

  test('clears every device at once', () async {
    await repository.save(tv);
    await repository.save(tv.copyWith(host: '192.168.1.21'));

    await repository.clear();

    expect(await repository.loadAll(), isEmpty);
  });

  test('skips corrupt entries instead of failing', () async {
    SharedPreferences.setMockInitialValues({
      'devices.v1': [
        'not json',
        '{"name":"x","host":"1.1.1.1","platform":"unknown"}',
      ],
    });
    expect(await DeviceRepository().loadAll(), isEmpty);
  });
}
