import '../core/models/tv_device.dart';
import '../core/models/tv_platform.dart';
import '../core/tv_controller.dart';

/// Everything the app needs to know about one TV platform. Adding support for
/// a new platform means implementing this and registering it in
/// `PlatformRegistry`.
abstract interface class TvPlatformDriver {
  TvPlatform get platform;

  /// TCP ports that identify this platform during network discovery.
  List<int> get discoveryPorts;

  TvController createController(TvDevice device);

  /// Best-effort lookup of the user-facing TV name. Returns null if unknown.
  Future<String?> fetchDeviceName(String host);
}
