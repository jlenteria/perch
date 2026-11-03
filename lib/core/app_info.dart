import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Static project metadata plus the version read from the platform package.
@immutable
class AppInfo {
  const AppInfo({required this.version, required this.buildNumber});

  factory AppInfo.fromPackage(PackageInfo info) =>
      AppInfo(version: info.version, buildNumber: info.buildNumber);

  /// The short name, used where space is tight: launcher labels, headers.
  static const name = 'Perch';

  /// What the app is, shown beside the name.
  static const category = 'Universal TV Remote';

  /// The full title for store listings, window titles and the task switcher.
  /// Mirrored in fastlane/metadata; stores cap it at 30 characters.
  static const listingTitle = '$name: $category';

  static const tagline = 'One remote for every TV in the house';
  static const supportEmail = 'jlenteria98@gmail.com';
  static const repositoryUrl = 'https://github.com/jlenteria/perch';

  /// The remote-control mark, rendered by `scripts/generate_icons.py`.
  static const logoAsset = 'assets/logo.png';

  /// Falls back to an "unknown" version when the platform plugin is
  /// unavailable instead of blocking the About/Support pages.
  static Future<AppInfo> load() async {
    try {
      return AppInfo.fromPackage(await PackageInfo.fromPlatform());
    } on Exception {
      return const AppInfo(version: 'unknown', buildNumber: '');
    }
  }

  final String version;
  final String buildNumber;

  String get displayVersion =>
      buildNumber.isEmpty ? version : '$version ($buildNumber)';
}
