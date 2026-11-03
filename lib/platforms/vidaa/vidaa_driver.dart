import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../tv_platform_driver.dart';
import 'vidaa_controller.dart';

class VidaaDriver implements TvPlatformDriver {
  const VidaaDriver();

  @override
  TvPlatform get platform => TvPlatform.vidaa;

  @override
  List<int> get discoveryPorts => const [VidaaController.port];

  @override
  TvController createController(TvDevice device) => VidaaController(device);

  // VIDAA exposes no unauthenticated name endpoint.
  @override
  Future<String?> fetchDeviceName(String host) async => null;
}
