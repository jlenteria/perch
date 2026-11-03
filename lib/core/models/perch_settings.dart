import 'package:flutter/foundation.dart';
import 'tv_device.dart';

/// How fast a held key repeats, for volume, channel and navigation.
enum KeyRepeatSpeed {
  slow(Duration(milliseconds: 300), 'Slow'),
  normal(Duration(milliseconds: 180), 'Normal'),
  fast(Duration(milliseconds: 110), 'Fast');

  const KeyRepeatSpeed(this.interval, this.label);

  /// Delay between two repeats.
  final Duration interval;

  /// What the choice is called in Settings.
  final String label;

  static KeyRepeatSpeed fromName(Object? value) =>
      values.firstWhere((speed) => speed.name == value, orElse: () => normal);
}

/// Preferences that outlive a session, stored next to the saved TVs.
@immutable
class PerchSettings {
  const PerchSettings({
    this.haptics = true,
    this.repeatSpeed = KeyRepeatSpeed.normal,
    this.resumeLastTv = false,
    this.lastHost,
  });

  /// Tolerant of missing, extra and wrongly typed fields: a settings file
  /// written by a newer build must never stop the app from starting.
  factory PerchSettings.fromJson(Map<String, Object?> json) {
    final haptics = json['haptics'];
    final resumeLastTv = json['resumeLastTv'];
    final lastHost = json['lastHost'];
    return PerchSettings(
      haptics: haptics is bool ? haptics : true,
      repeatSpeed: KeyRepeatSpeed.fromName(json['repeatSpeed']),
      resumeLastTv: resumeLastTv is bool ? resumeLastTv : false,
      lastHost: lastHost is String && lastHost.isNotEmpty ? lastHost : null,
    );
  }

  static const defaults = PerchSettings();

  /// A short tap each time a remote key is pressed.
  final bool haptics;

  final KeyRepeatSpeed repeatSpeed;

  /// Open the last used TV as soon as the app starts.
  final bool resumeLastTv;

  /// Host of the TV last opened from the list, so [resumeLastTv] has a target.
  final String? lastHost;

  PerchSettings copyWith({
    bool? haptics,
    KeyRepeatSpeed? repeatSpeed,
    bool? resumeLastTv,
    String? lastHost,
    bool clearLastHost = false,
  }) {
    return PerchSettings(
      haptics: haptics ?? this.haptics,
      repeatSpeed: repeatSpeed ?? this.repeatSpeed,
      resumeLastTv: resumeLastTv ?? this.resumeLastTv,
      lastHost: clearLastHost ? null : lastHost ?? this.lastHost,
    );
  }

  Map<String, Object?> toJson() => {
    'haptics': haptics,
    'repeatSpeed': repeatSpeed.name,
    'resumeLastTv': resumeLastTv,
    'lastHost': lastHost,
  };

  /// The saved TV to open on launch, if resuming is on and it still exists.
  TvDevice? resumeTarget(Iterable<TvDevice> devices) {
    final host = lastHost;
    if (!resumeLastTv || host == null) return null;
    for (final device in devices) {
      if (device.host == host) return device;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is PerchSettings &&
      other.haptics == haptics &&
      other.repeatSpeed == repeatSpeed &&
      other.resumeLastTv == resumeLastTv &&
      other.lastHost == lastHost;

  @override
  int get hashCode => Object.hash(haptics, repeatSpeed, resumeLastTv, lastHost);
}
