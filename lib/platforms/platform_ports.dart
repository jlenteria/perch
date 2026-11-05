import '../core/models/tv_platform.dart';
import 'android_tv/pairing_client.dart';
import 'android_tv/remote_session.dart';
import 'eshare/eshare_controller.dart';
import 'eshare/eshare_driver.dart';
import 'lg/lg_controller.dart';
import 'roku/roku_controller.dart';
import 'samsung/samsung_controller.dart';
import 'vidaa/vidaa_controller.dart';

/// A network service a TV may expose, shown in Help so users can check their
/// firewall or router when discovery fails.
class TvPort {
  const TvPort({
    required this.port,
    required this.protocol,
    required this.service,
  });

  final int port;
  final String protocol;
  final String service;

  String get label => '$protocol/$port — $service';
}

/// The ports this app uses per platform.
///
/// Only the control ports are probed during discovery. The auxiliary services
/// are listed for troubleshooting: they are usually open on the TV but the app
/// does not depend on them.
abstract final class PlatformPorts {
  static const vidaa = [
    TvPort(
      port: VidaaController.port,
      protocol: 'TCP',
      service: 'MQTT remote control',
    ),
    TvPort(
      port: 36671,
      protocol: 'UDP',
      service: 'Hisense discovery broadcast',
    ),
    TvPort(port: 1900, protocol: 'UDP', service: 'SSDP / UPnP discovery'),
    TvPort(port: 38400, protocol: 'TCP', service: 'UPnP device description'),
  ];

  static const androidTv = [
    TvPort(
      port: AndroidTvRemoteSession.port,
      protocol: 'TCP',
      service: 'Remote commands (TLS)',
    ),
    TvPort(
      port: AndroidTvPairingClient.port,
      protocol: 'TCP',
      service: 'Pairing (TLS)',
    ),
    TvPort(
      port: 8008,
      protocol: 'TCP',
      service: 'Google Cast setup (device name)',
    ),
  ];

  static const roku = [
    TvPort(
      port: RokuController.port,
      protocol: 'TCP',
      service: 'External Control Protocol',
    ),
  ];

  static const samsung = [
    TvPort(
      port: SamsungController.securePort,
      protocol: 'TCP',
      service: 'Remote control (TLS)',
    ),
    TvPort(
      port: SamsungController.plainPort,
      protocol: 'TCP',
      service: 'Remote control, pre-2016 models',
    ),
  ];

  static const lg = [
    TvPort(
      port: LgController.securePort,
      protocol: 'TCP',
      service: 'SSAP control (TLS)',
    ),
    TvPort(
      port: LgController.plainPort,
      protocol: 'TCP',
      service: 'SSAP control, older models',
    ),
  ];

  static const eshare = [
    TvPort(
      port: EShareController.port,
      protocol: 'TCP',
      service: 'EShare remote commands',
    ),
    TvPort(
      port: EShareDriver.httpPort,
      protocol: 'TCP',
      service: 'EShare web server (device name)',
    ),
    TvPort(port: 48689, protocol: 'UDP', service: 'EShare discovery'),
  ];

  static List<TvPort> forPlatform(TvPlatform platform) => switch (platform) {
    TvPlatform.vidaa => vidaa,
    TvPlatform.androidTv => androidTv,
    TvPlatform.roku => roku,
    TvPlatform.samsung => samsung,
    TvPlatform.lg => lg,
    TvPlatform.eshare => eshare,
  };
}
