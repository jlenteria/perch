import 'dart:convert';

import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/http_text.dart';
import '../tv_platform_driver.dart';
import 'samsung_controller.dart';

class SamsungDriver implements TvPlatformDriver {
  const SamsungDriver();

  @override
  TvPlatform get platform => TvPlatform.samsung;

  @override
  List<int> get discoveryPorts => SamsungController.ports;

  @override
  TvController createController(TvDevice device) => SamsungController(device);

  @override
  Future<String?> fetchDeviceName(String host) async {
    final body = await tryHttpGetText(
      Uri.http('$host:${SamsungController.plainPort}', '/api/v2/'),
    );
    if (body == null) return null;
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final name =
          (json['device'] as Map<String, dynamic>?)?['name'] ?? json['name'];
      return name is String ? name.replaceFirst('[TV] ', '') : null;
    } on FormatException {
      return null;
    }
  }
}
