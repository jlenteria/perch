import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../tv_platform_driver.dart';
import 'lg_controller.dart';

class LgDriver implements TvPlatformDriver {
  const LgDriver();

  @override
  TvPlatform get platform => TvPlatform.lg;

  @override
  List<int> get discoveryPorts => LgController.ports;

  @override
  TvController createController(TvDevice device) => LgController(device);

  // The name is only available after pairing.
  @override
  Future<String?> fetchDeviceName(String host) async => null;
}
