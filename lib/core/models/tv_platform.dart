/// TV operating systems the app can control.
///
/// The enum name is persisted, so existing values must not be renamed.
enum TvPlatform {
  vidaa(
    label: 'VIDAA (Hisense / DeVant)',
    shortLabel: 'VIDAA',
    transport: 'MQTT',
    defaultDeviceName: 'VIDAA TV',
  ),
  androidTv(
    label: 'Android TV / Google TV',
    shortLabel: 'Google TV',
    transport: 'Remote v2 · TLS',
    defaultDeviceName: 'Android TV',
  ),
  roku(
    label: 'Roku',
    shortLabel: 'Roku',
    transport: 'ECP · HTTP',
    defaultDeviceName: 'Roku TV',
  ),
  samsung(
    label: 'Samsung Tizen',
    shortLabel: 'Tizen',
    transport: 'WebSocket',
    defaultDeviceName: 'Samsung TV',
  ),
  lg(
    label: 'LG webOS',
    shortLabel: 'webOS',
    transport: 'SSAP · WebSocket',
    defaultDeviceName: 'LG TV',
  ),
  eshare(
    label: 'EShare Smart TV (Haier / CVTE)',
    shortLabel: 'EShare',
    transport: 'EShare · TCP',
    defaultDeviceName: 'Smart TV',
  );

  const TvPlatform({
    required this.label,
    required this.shortLabel,
    required this.transport,
    required this.defaultDeviceName,
  });

  final String label;

  /// Fits a chip: "VIDAA", "Google TV", "Tizen".
  final String shortLabel;

  /// The protocol the app speaks to this platform, shown on the remote.
  final String transport;

  final String defaultDeviceName;
}
