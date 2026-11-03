import 'package:flutter/foundation.dart';

import 'tv_platform.dart';

@immutable
class TvDevice {
  const TvDevice({
    required this.name,
    required this.host,
    required this.platform,
    this.credential,
  });

  factory TvDevice.fromJson(Map<String, dynamic> json) => TvDevice(
    name: json['name'] as String,
    host: json['host'] as String,
    platform: TvPlatform.values.byName(json['platform'] as String),
    credential: json['credential'] as String?,
  );

  final String name;

  /// IPv4 address of the TV on the local network.
  final String host;

  final TvPlatform platform;

  /// Pairing token / client key issued by the TV, if the platform uses one.
  final String? credential;

  String get id => '${platform.name}@$host';

  TvDevice copyWith({
    String? name,
    String? host,
    TvPlatform? platform,
    String? credential,
  }) {
    return TvDevice(
      name: name ?? this.name,
      host: host ?? this.host,
      platform: platform ?? this.platform,
      credential: credential ?? this.credential,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'host': host,
    'platform': platform.name,
    'credential': ?credential,
  };

  @override
  bool operator ==(Object other) =>
      other is TvDevice &&
      other.name == name &&
      other.host == host &&
      other.platform == platform &&
      other.credential == credential;

  @override
  int get hashCode => Object.hash(name, host, platform, credential);

  @override
  String toString() => 'TvDevice($name, ${platform.name}, $host)';
}
