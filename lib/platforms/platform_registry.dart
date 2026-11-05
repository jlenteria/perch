import '../core/models/tv_device.dart';
import '../core/models/tv_platform.dart';
import '../core/tv_controller.dart';
import 'android_tv/android_tv_driver.dart';
import 'eshare/eshare_driver.dart';
import 'lg/lg_driver.dart';
import 'roku/roku_driver.dart';
import 'samsung/samsung_driver.dart';
import 'tv_platform_driver.dart';
import 'vidaa/vidaa_driver.dart';

abstract final class PlatformRegistry {
  /// Ordered by discovery priority: when a host exposes ports of several
  /// platforms, the first match wins.
  static const List<TvPlatformDriver> drivers = [
    VidaaDriver(),
    AndroidTvDriver(),
    RokuDriver(),
    SamsungDriver(),
    LgDriver(),
    EShareDriver(),
  ];

  static TvPlatformDriver driverFor(TvPlatform platform) =>
      drivers.firstWhere((driver) => driver.platform == platform);

  static TvController createController(TvDevice device) =>
      driverFor(device.platform).createController(device);
}
