import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../settings/perch_settings_scope.dart';

/// The one place a remote press is acknowledged physically, so the Settings
/// toggle covers every key without each widget checking it.
abstract final class PerchHaptics {
  static void tap(BuildContext context) {
    final enabled = PerchSettingsScope.read(context)?.value.haptics ?? true;
    if (enabled) unawaited(HapticFeedback.lightImpact());
  }
}
