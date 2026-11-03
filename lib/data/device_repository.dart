import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/tv_device.dart';

/// Persists the user's TVs. A host address identifies a TV uniquely.
class DeviceRepository {
  static const _storageKey = 'devices.v1';

  Future<List<TvDevice>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final entries = prefs.getStringList(_storageKey) ?? const [];
    return [for (final entry in entries) ?_decode(entry)];
  }

  /// Inserts or replaces the TV with the same host. A stored pairing
  /// credential is kept unless the platform changed.
  Future<List<TvDevice>> save(TvDevice device) async {
    final devices = await loadAll();
    final index = devices.indexWhere((d) => d.host == device.host);
    if (index == -1) {
      devices.add(device);
    } else {
      final existing = devices[index];
      final keepCredential =
          existing.platform == device.platform && device.credential == null;
      devices[index] = keepCredential
          ? device.copyWith(credential: existing.credential)
          : device;
    }
    await _persist(devices);
    return devices;
  }

  Future<List<TvDevice>> remove(TvDevice device) async {
    final devices = await loadAll()
      ..removeWhere((d) => d.host == device.host);
    await _persist(devices);
    return devices;
  }

  /// Forgets every saved TV and the pairing stored with it.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  Future<void> _persist(List<TvDevice> devices) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_storageKey, [
      for (final d in devices) jsonEncode(d.toJson()),
    ]);
  }

  TvDevice? _decode(String entry) {
    try {
      return TvDevice.fromJson(jsonDecode(entry) as Map<String, dynamic>);
    } on Object catch (e) {
      developer.log(
        'Skipping unreadable device entry',
        name: 'DeviceRepository',
        error: e,
      );
      return null;
    }
  }
}
