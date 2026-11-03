import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/perch_settings.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/data/settings_controller.dart';
import 'package:perch/data/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an empty store gives the defaults', () async {
    final settings = await SettingsRepository().load();
    expect(settings, PerchSettings.defaults);
    expect(settings.haptics, isTrue);
    expect(settings.repeatSpeed, KeyRepeatSpeed.normal);
    expect(settings.resumeLastTv, isFalse);
    expect(settings.lastHost, isNull);
  });

  test('every choice survives a round trip', () async {
    final repository = SettingsRepository();
    const settings = PerchSettings(
      haptics: false,
      repeatSpeed: KeyRepeatSpeed.fast,
      resumeLastTv: true,
      lastHost: '192.168.1.24',
    );

    await repository.save(settings);

    expect(await repository.load(), settings);
  });

  test('corrupt JSON falls back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      SettingsRepository.storageKey: '{not json',
    });

    expect(await SettingsRepository().load(), PerchSettings.defaults);
  });

  test('a record that is not an object falls back to the defaults', () async {
    SharedPreferences.setMockInitialValues({
      SettingsRepository.storageKey: jsonEncode([1, 2, 3]),
    });

    expect(await SettingsRepository().load(), PerchSettings.defaults);
  });

  test('unknown and wrongly typed fields fall back individually', () async {
    SharedPreferences.setMockInitialValues({
      SettingsRepository.storageKey: jsonEncode({
        'haptics': 'yes',
        'repeatSpeed': 'warp',
        'resumeLastTv': 1,
        'lastHost': 42,
      }),
    });

    expect(await SettingsRepository().load(), PerchSettings.defaults);
  });

  test('a theme mode left by an older build is ignored', () async {
    SharedPreferences.setMockInitialValues({
      SettingsRepository.storageKey: jsonEncode({'themeMode': 'light'}),
    });

    expect(await SettingsRepository().load(), PerchSettings.defaults);
  });

  test('an empty host is not remembered', () async {
    SharedPreferences.setMockInitialValues({
      SettingsRepository.storageKey: jsonEncode({'lastHost': ''}),
    });

    expect((await SettingsRepository().load()).lastHost, isNull);
  });

  test('clear removes the stored record', () async {
    final repository = SettingsRepository();
    await repository.save(const PerchSettings(haptics: false));
    await repository.clear();

    expect(await repository.load(), PerchSettings.defaults);
  });

  test('changes are announced and written as they happen', () async {
    final repository = SettingsRepository();
    final controller = SettingsController(
      initial: PerchSettings.defaults,
      store: repository,
    );
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setHaptics(false);
    await pumpEventQueue();
    controller.setRepeatSpeed(KeyRepeatSpeed.slow);
    await pumpEventQueue();
    controller.setResumeLastTv(true);
    await pumpEventQueue();
    controller.rememberLastHost('192.168.1.24');
    await pumpEventQueue();

    expect(notifications, 4);
    final stored = await repository.load();
    expect(stored.haptics, isFalse);
    expect(stored.repeatSpeed, KeyRepeatSpeed.slow);
    expect(stored.resumeLastTv, isTrue);
    expect(stored.lastHost, '192.168.1.24');

    controller.forgetLastHost();
    await pumpEventQueue();
    expect((await repository.load()).lastHost, isNull);
  });

  test('setting the same value does not notify', () {
    final controller = SettingsController(initial: PerchSettings.defaults);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    controller.setHaptics(true);

    expect(notifications, 0);
  });

  group('resume target', () {
    const livingRoom = TvDevice(
      name: 'Living Room',
      host: '192.168.1.24',
      platform: TvPlatform.samsung,
    );
    const bedroom = TvDevice(
      name: 'Bedroom',
      host: '192.168.1.31',
      platform: TvPlatform.roku,
    );

    test('is the saved TV last opened from the list', () {
      const settings = PerchSettings(
        resumeLastTv: true,
        lastHost: '192.168.1.31',
      );
      expect(settings.resumeTarget([livingRoom, bedroom]), bedroom);
    });

    test('is nothing when resuming is off', () {
      const settings = PerchSettings(lastHost: '192.168.1.31');
      expect(settings.resumeTarget([bedroom]), isNull);
    });

    test('is nothing when that TV has been forgotten', () {
      const settings = PerchSettings(
        resumeLastTv: true,
        lastHost: '192.168.1.99',
      );
      expect(settings.resumeTarget([livingRoom, bedroom]), isNull);
    });

    test('is nothing before any TV has been opened', () {
      const settings = PerchSettings(resumeLastTv: true);
      expect(settings.resumeTarget([livingRoom]), isNull);
    });
  });

  test('key repeat speeds get slower in order', () {
    expect(
      KeyRepeatSpeed.slow.interval,
      greaterThan(KeyRepeatSpeed.normal.interval),
    );
    expect(
      KeyRepeatSpeed.normal.interval,
      greaterThan(KeyRepeatSpeed.fast.interval),
    );
  });
}
