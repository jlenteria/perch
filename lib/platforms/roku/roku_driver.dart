import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/http_text.dart';
import '../tv_platform_driver.dart';
import 'roku_controller.dart';

class RokuDriver implements TvPlatformDriver {
  const RokuDriver();

  static final _namePattern = RegExp(
    r'<(?:user-device-name|friendly-device-name)>([^<]+)<',
  );

  @override
  TvPlatform get platform => TvPlatform.roku;

  @override
  List<int> get discoveryPorts => const [RokuController.port];

  @override
  TvController createController(TvDevice device) => RokuController(device);

  @override
  Future<String?> fetchDeviceName(String host) async {
    final xml = await tryHttpGetText(RokuController.deviceInfoUri(host));
    return xml == null ? null : _namePattern.firstMatch(xml)?.group(1)?.trim();
  }
}
