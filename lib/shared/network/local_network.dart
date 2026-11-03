import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';

abstract final class LocalNetwork {
  /// The device's private IPv4 address on the current network, or null when
  /// not connected to a LAN.
  static Future<String?> currentIPv4() async {
    try {
      final wifiIp = await NetworkInfo().getWifiIP();
      if (wifiIp != null && isPrivateIPv4(wifiIp)) return wifiIp;
    } on Exception {
      // The plugin is unavailable on some platforms; fall back below.
    }

    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (!address.isLoopback && isPrivateIPv4(address.address)) {
          return address.address;
        }
      }
    }
    return null;
  }

  static bool isValidIPv4(String value) {
    final parts = value.split('.');
    return parts.length == 4 &&
        parts.every((part) {
          final n = int.tryParse(part);
          return n != null && n >= 0 && n <= 255 && part == '$n';
        });
  }

  static bool isPrivateIPv4(String value) {
    if (!isValidIPv4(value)) return false;
    final [a, b, ...] = value.split('.').map(int.parse).toList();
    return a == 10 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168);
  }

  /// All other host addresses in the /24 subnet of [ip].
  static List<String> subnetHosts(String ip) {
    final prefix = ip.substring(0, ip.lastIndexOf('.') + 1);
    return [
      for (var i = 1; i < 255; i++)
        if ('$prefix$i' != ip) '$prefix$i',
    ];
  }
}
