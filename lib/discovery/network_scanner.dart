import 'dart:async';

import '../core/errors/tv_exception.dart';
import '../core/models/tv_brand.dart';
import '../core/models/tv_device.dart';
import '../platforms/platform_registry.dart';
import '../platforms/tv_platform_driver.dart';
import '../shared/network/local_network.dart';
import '../shared/network/port_probe.dart';

/// Discovers TVs by probing every registered platform's ports on each host
/// of the local /24 subnet. Works on any network without configuration.
class NetworkScanner {
  NetworkScanner({this._drivers = PlatformRegistry.drivers});

  /// Each in-flight host opens one socket per probed port; this keeps the
  /// total well below the default per-process file descriptor limits.
  static const _concurrentHosts = 24;

  final List<TvPlatformDriver> _drivers;
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;

  /// Scans the current network. [onFound] fires as soon as each TV is
  /// identified; [onProgress] reports completion from 0.0 to 1.0.
  ///
  /// Throws [NoLocalNetworkException] when not connected to a local network.
  Future<List<TvDevice>> scan({
    void Function(TvDevice device)? onFound,
    void Function(double progress)? onProgress,
  }) async {
    _cancelled = false;
    final localIp = await LocalNetwork.currentIPv4();
    if (localIp == null) throw const NoLocalNetworkException();

    final hosts = LocalNetwork.subnetHosts(localIp);
    final found = <TvDevice>[];
    var nextIndex = 0;
    var completed = 0;

    Future<void> worker() async {
      while (!_cancelled && nextIndex < hosts.length) {
        final host = hosts[nextIndex++];
        final device = await identify(host);
        if (device != null && !_cancelled) {
          found.add(device);
          onFound?.call(device);
        }
        onProgress?.call(++completed / hosts.length);
      }
    }

    await Future.wait(List.generate(_concurrentHosts, (_) => worker()));
    return found;
  }

  /// Probes a single [host] and returns the TV it hosts, if recognised.
  Future<TvDevice?> identify(String host) async {
    final ports = {
      for (final driver in _drivers) ...driver.discoveryPorts,
    }.toList();
    final results = await Future.wait(
      ports.map((port) => isPortOpen(host, port)),
    );
    final openPorts = {
      for (final (i, port) in ports.indexed)
        if (results[i]) port,
    };
    if (openPorts.isEmpty) return null;

    for (final driver in _drivers) {
      if (driver.discoveryPorts.any(openPorts.contains)) {
        final name = await driver.fetchDeviceName(host);
        return TvDevice(
          name: name ?? driver.platform.defaultDeviceName,
          host: host,
          platform: driver.platform,
          brand: TvBrand.fromName(name),
        );
      }
    }
    return null;
  }
}
