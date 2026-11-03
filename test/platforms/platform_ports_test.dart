import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/platforms/platform_ports.dart';
import 'package:perch/platforms/platform_registry.dart';

void main() {
  test('every platform documents its ports', () {
    for (final platform in TvPlatform.values) {
      expect(
        PlatformPorts.forPlatform(platform),
        isNotEmpty,
        reason: '$platform',
      );
    }
  });

  test('discovery ports are a subset of the documented control ports', () {
    for (final driver in PlatformRegistry.drivers) {
      final documented = {
        for (final port in PlatformPorts.forPlatform(driver.platform))
          port.port,
      };
      for (final port in driver.discoveryPorts) {
        expect(
          documented,
          contains(port),
          reason: '${driver.platform} probes undocumented $port',
        );
      }
    }
  });

  test('VIDAA documents the MQTT control port plus discovery helpers', () {
    final ports = PlatformPorts.forPlatform(TvPlatform.vidaa);
    expect(ports.map((p) => p.port), containsAll([36669, 36671, 1900, 38400]));
    expect(ports.firstWhere((p) => p.port == 36669).service, contains('MQTT'));
  });

  test('port labels include protocol and number', () {
    const port = TvPort(
      port: 36669,
      protocol: 'TCP',
      service: 'MQTT remote control',
    );
    expect(port.label, 'TCP/36669 — MQTT remote control');
  });
}
