import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../core/models/perch_settings.dart';
import 'settings_repository.dart';

/// Holds the current preferences and writes changes back as they happen.
///
/// The app reads settings in a few places (haptics, key repeat, launch), so a
/// single controller keeps them consistent instead of each screen re-reading
/// storage.
class SettingsController extends ChangeNotifier {
  SettingsController({required PerchSettings initial, this.store})
    : _value = initial;

  PerchSettings _value;

  /// Where changes are written; null keeps them in memory (tests, previews).
  final SettingsRepository? store;

  PerchSettings get value => _value;

  void setHaptics(bool enabled) => _update(_value.copyWith(haptics: enabled));

  void setRepeatSpeed(KeyRepeatSpeed speed) =>
      _update(_value.copyWith(repeatSpeed: speed));

  void setResumeLastTv(bool enabled) =>
      _update(_value.copyWith(resumeLastTv: enabled));

  /// Remembers which TV was opened, so resuming on launch has a target.
  void rememberLastHost(String host) =>
      _update(_value.copyWith(lastHost: host));

  void forgetLastHost() => _update(_value.copyWith(clearLastHost: true));

  void _update(PerchSettings next) {
    if (next == _value) return;
    _value = next;
    notifyListeners();
    final store = this.store;
    if (store != null) unawaited(_persist(store, next));
  }

  Future<void> _persist(
    SettingsRepository store,
    PerchSettings settings,
  ) async {
    try {
      await store.save(settings);
    } on Object catch (e) {
      // A failed save only means the choice lasts for this session; there is
      // nothing the user can usefully do about it, so it is logged, not shown.
      developer.log(
        'Could not save settings',
        name: 'SettingsController',
        error: e,
      );
    }
  }
}
