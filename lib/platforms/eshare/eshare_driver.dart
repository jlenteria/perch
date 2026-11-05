import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/http_text.dart';
import '../tv_platform_driver.dart';
import 'eshare_controller.dart';

class EShareDriver implements TvPlatformDriver {
  const EShareDriver();

  /// EShareServer's web server, which reports the receiver name.
  static const httpPort = 8000;

  /// The reply is JavaScript-style, not JSON: `{status:'ok',deviceName:'…'}`.
  static final _namePattern = RegExp(r"""deviceName['"]?\s*:\s*['"]([^'"]+)""");

  @override
  TvPlatform get platform => TvPlatform.eshare;

  @override
  List<int> get discoveryPorts => const [EShareController.port];

  @override
  TvController createController(TvDevice device) => EShareController(device);

  @override
  Future<String?> fetchDeviceName(String host) async {
    final body = await tryHttpGetText(
      Uri.http('$host:$httpPort', '/remote/get_wifi_info', {
        'm_action': 'get_wifi_info',
      }),
    );
    return body == null ? null : parseName(body);
  }

  static String? parseName(String body) {
    final name = _namePattern.firstMatch(body)?.group(1)?.trim();
    return name == null || name.isEmpty ? null : name;
  }
}
