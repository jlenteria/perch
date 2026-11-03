import 'dart:convert';
import 'dart:developer' as developer;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/models/perch_settings.dart';

/// Persists preferences in one versioned record, next to `devices.v1`.
class SettingsRepository {
  static const storageKey = 'settings.v1';

  /// Never throws: an unreadable or unavailable store falls back to defaults,
  /// so a corrupt preference cannot keep the app from starting.
  Future<PerchSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null) return PerchSettings.defaults;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return PerchSettings.fromJson(decoded);
      }
      developer.log(
        'Ignoring settings that are not a JSON object',
        name: 'SettingsRepository',
      );
    } on Object catch (e) {
      developer.log(
        'Could not read settings; using defaults',
        name: 'SettingsRepository',
        error: e,
      );
    }
    return PerchSettings.defaults;
  }

  Future<void> save(PerchSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(settings.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }
}
