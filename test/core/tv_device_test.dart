import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/remote_key.dart';
import 'package:perch/core/models/tv_brand.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';

void main() {
  group('TvDevice', () {
    const device = TvDevice(
      name: 'Living room',
      host: '10.0.0.5',
      platform: TvPlatform.androidTv,
      credential: 'secret',
    );

    const branded = TvDevice(
      name: 'Haier TV',
      host: '10.0.0.6',
      platform: TvPlatform.androidTv,
      brand: TvBrand.haier,
    );

    test('survives a JSON round trip', () {
      expect(TvDevice.fromJson(device.toJson()), device);
      expect(TvDevice.fromJson(branded.toJson()), branded);
    });

    test('omits a missing credential from JSON', () {
      final json = device.copyWith().toJson()..remove('credential');
      expect(TvDevice.fromJson(json).credential, isNull);
    });

    test('omits a missing brand from JSON', () {
      expect(device.toJson().containsKey('brand'), isFalse);
    });

    test('shows the brand ahead of the platform', () {
      expect(branded.platformLabel, 'Haier');
      expect(branded.platformDescription, 'Haier · Android TV / Google TV');
    });

    test('id combines platform and host', () {
      expect(device.id, 'androidTv@10.0.0.5');
    });
  });

  group('RemoteKey.digit', () {
    test('maps digits to number keys', () {
      expect(RemoteKey.digit(0), RemoteKey.num0);
      expect(RemoteKey.digit(9), RemoteKey.num9);
    });

    test('rejects values outside 0-9', () {
      expect(() => RemoteKey.digit(10), throwsRangeError);
    });
  });
}
