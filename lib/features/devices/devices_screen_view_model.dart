import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../core/app_info.dart';
import '../../core/models/tv_device.dart';
import '../../core/tv_controller.dart';
import '../../data/device_repository.dart';
import '../../discovery/network_scanner.dart';
import '../../shared/network/local_network.dart';

enum ScanOutcome { found, nothingFound, cancelled }

/// State for [DevicesScreen]: saved TVs, discovery and edits.
class DevicesScreenViewModel extends ChangeNotifier {
  DevicesScreenViewModel({
    required this._repository,
    NetworkScanner Function()? scannerFactory,
    Future<String?> Function()? localAddress,
    Future<AppInfo> Function()? appInfo,
  }) : _createScanner = scannerFactory ?? NetworkScanner.new,
       _localAddress = localAddress ?? LocalNetwork.currentIPv4,
       _loadAppInfo = appInfo ?? AppInfo.load;

  final DeviceRepository _repository;
  final NetworkScanner Function() _createScanner;
  final Future<String?> Function() _localAddress;
  final Future<AppInfo> Function() _loadAppInfo;

  NetworkScanner? _activeScan;
  List<TvDevice> _saved = const [];
  final List<TvDevice> _discovered = [];
  final _lastStatus = <String, ConnectionStatus>{};
  bool _isLoading = true;
  double? _scanProgress;
  DateTime? _lastScanAt;
  String? _localIp;
  AppInfo? _appInfo;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  bool get isScanning => _scanProgress != null;
  double? get scanProgress => _scanProgress;
  List<TvDevice> get savedDevices => List.unmodifiable(_saved);

  /// When the last scan in this session finished, or null if none has.
  DateTime? get lastScanAt => _lastScanAt;

  /// The /24 range a scan covers, e.g. "192.168.1.0/24"; null when this
  /// device is not on a private network.
  String? get scanRange {
    final ip = _localIp;
    if (ip == null) return null;
    return '${ip.substring(0, ip.lastIndexOf('.'))}.0/24';
  }

  String? get appVersion => _appInfo?.version;

  /// Discovered TVs that are not saved yet.
  List<TvDevice> get newDevices {
    final savedHosts = {for (final d in _saved) d.host};
    return [
      for (final d in _discovered)
        if (!savedHosts.contains(d.host)) d,
    ];
  }

  Future<void> load() async {
    _saved = await _repository.loadAll();
    _isLoading = false;
    _notify();
    unawaited(_loadEnvironment());
  }

  /// The network and version shown in the header. Neither blocks the list.
  Future<void> _loadEnvironment() async {
    try {
      _localIp = await _localAddress();
      _appInfo ??= await _loadAppInfo();
    } on Object catch (e) {
      developer.log(
        'Could not read network or version',
        name: 'DevicesScreenViewModel',
        error: e,
      );
    }
    _notify();
  }

  /// Scans the local network. Throws a `TvException` if scanning is impossible.
  Future<ScanOutcome> scan() async {
    if (isScanning) return ScanOutcome.cancelled;
    final scanner = _activeScan = _createScanner();
    _discovered.clear();
    _scanProgress = 0;
    _notify();

    try {
      await scanner.scan(
        onFound: (device) {
          _discovered.add(device);
          _notify();
        },
        onProgress: (progress) {
          _scanProgress = progress;
          _notify();
        },
      );
      if (!scanner.isCancelled) _lastScanAt = DateTime.now();
    } finally {
      _activeScan = null;
      _scanProgress = null;
      _notify();
    }

    if (scanner.isCancelled) return ScanOutcome.cancelled;
    return _discovered.isEmpty ? ScanOutcome.nothingFound : ScanOutcome.found;
  }

  void cancelScan() => _activeScan?.cancel();

  /// Identifies the TV at [host], or returns null if none is recognised.
  Future<TvDevice?> detect(String host) => _createScanner().identify(host);

  /// Saves [device] and returns the stored version (with any kept credential).
  Future<TvDevice> save(TvDevice device) async {
    _saved = await _repository.save(device);
    _notify();
    return _saved.firstWhere((d) => d.host == device.host);
  }

  Future<void> rename(TvDevice device, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed == device.name) return;
    await save(device.copyWith(name: trimmed));
  }

  Future<void> remove(TvDevice device) async {
    _saved = await _repository.remove(device);
    _lastStatus.remove(device.id);
    _notify();
  }

  /// Removes every saved TV and its pairing. The session's scan results are
  /// dropped too, so the list does not immediately offer the same TVs back.
  Future<void> forgetAll() async {
    await _repository.clear();
    _saved = const [];
    _discovered.clear();
    _lastStatus.clear();
    _notify();
  }

  /// Re-reads storage, e.g. after a remote session stored a new credential.
  Future<void> refresh() => load();

  /// The state the TV was left in by the last remote session, or null if this
  /// app has never connected to it. Only an open remote screen can observe the
  /// live status, so the list remembers what it was told.
  ConnectionStatus? statusFor(TvDevice device) => _lastStatus[device.id];

  void reportStatus(TvDevice device, ConnectionStatus status) {
    if (_lastStatus[device.id] == status) return;
    _lastStatus[device.id] = status;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    cancelScan();
    super.dispose();
  }
}
