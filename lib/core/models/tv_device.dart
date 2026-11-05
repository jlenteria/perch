import 'package:flutter/foundation.dart';

import 'tv_brand.dart';
import 'tv_platform.dart';

@immutable
class TvDevice {
  const TvDevice({
    required this.name,
    required this.host,
    required this.platform,
    this.brand,
    this.credential,
  });

  factory TvDevice.fromJson(Map<String, dynamic> json) => TvDevice(
    name: json['name'] as String,
    host: json['host'] as String,
    platform: TvPlatform.values.byName(json['platform'] as String),
    brand: switch (json['brand'] as String?) {
      null => null,
      final name => TvBrand.values.byName(name),
    },
    credential: json['credential'] as String?,
  );

  final String name;

  /// IPv4 address of the TV on the local network.
  final String host;

  final TvPlatform platform;

  /// The manufacturer or product family, when known. It is a display hint:
  /// [platform] still decides the transport.
  final TvBrand? brand;

  /// Pairing token / client key issued by the TV, if the platform uses one.
  final String? credential;

  String get id => '${platform.name}@$host';

  /// Short label for the card and the remote header.
  String get platformLabel => brand?.label ?? platform.shortLabel;

  /// Full label for the footer and action sheets.
  String get platformDescription =>
      brand == null ? platform.label : '${brand!.label} · ${platform.label}';

  TvDevice copyWith({
    String? name,
    String? host,
    TvPlatform? platform,
    TvBrand? brand,
    String? credential,
  }) {
    return TvDevice(
      name: name ?? this.name,
      host: host ?? this.host,
      platform: platform ?? this.platform,
      brand: brand ?? this.brand,
      credential: credential ?? this.credential,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'host': host,
    'platform': platform.name,
    'brand': ?brand?.name,
    'credential': ?credential,
  };

  @override
  bool operator ==(Object other) =>
      other is TvDevice &&
      other.name == name &&
      other.host == host &&
      other.platform == platform &&
      other.brand == brand &&
      other.credential == credential;

  @override
  int get hashCode => Object.hash(name, host, platform, brand, credential);

  @override
  String toString() => 'TvDevice($name, ${platform.name}, $host)';
}
