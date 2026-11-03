import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_app.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/platforms/platform_registry.dart';

void main() {
  test('every platform has exactly one driver', () {
    for (final platform in TvPlatform.values) {
      expect(
        PlatformRegistry.drivers.where((d) => d.platform == platform),
        hasLength(1),
        reason: '$platform',
      );
    }
  });

  test('discovery ports do not overlap between platforms', () {
    final seen = <int, TvPlatform>{};
    for (final driver in PlatformRegistry.drivers) {
      for (final port in driver.discoveryPorts) {
        expect(
          seen[port],
          isNull,
          reason: 'port $port claimed by ${seen[port]} and ${driver.platform}',
        );
        seen[port] = driver.platform;
      }
    }
  });

  test('createController returns a controller for every platform', () async {
    for (final platform in TvPlatform.values) {
      final device = TvDevice(name: 'TV', host: '10.0.0.2', platform: platform);
      final controller = PlatformRegistry.createController(device);
      expect(controller.device, device);
      await controller.dispose();
    }
  });

  test('every platform can open the app shortcuts', () async {
    for (final platform in TvPlatform.values) {
      final device = TvDevice(name: 'TV', host: '10.0.0.2', platform: platform);
      final controller = PlatformRegistry.createController(device);
      for (final app in TvApp.values) {
        expect(controller.supportsApp(app), isTrue, reason: '$platform $app');
      }
      await controller.dispose();
    }
  });
}
