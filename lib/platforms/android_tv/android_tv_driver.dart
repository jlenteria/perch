import 'dart:convert';

import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/tv_controller.dart';
import '../../shared/network/http_text.dart';
import '../tv_platform_driver.dart';
import 'android_tv_controller.dart';
import 'pairing_client.dart';
import 'remote_session.dart';

class AndroidTvDriver implements TvPlatformDriver {
  const AndroidTvDriver();

  /// Google Cast setup endpoint, available on most Android/Google TVs.
  static const _castSetupPort = 8008;

  @override
  TvPlatform get platform => TvPlatform.androidTv;

  @override
  List<int> get discoveryPorts => const [
    AndroidTvRemoteSession.port,
    AndroidTvPairingClient.port,
  ];

  @override
  TvController createController(TvDevice device) => AndroidTvController(device);

  @override
  Future<String?> fetchDeviceName(String host) async {
    final body = await tryHttpGetText(
      Uri.http('$host:$_castSetupPort', '/setup/eureka_info'),
    );
    if (body == null) return null;
    try {
      final name = (jsonDecode(body) as Map<String, dynamic>)['name'];
      return name is String && name.isNotEmpty ? name : null;
    } on FormatException {
      return null;
    }
  }
}
