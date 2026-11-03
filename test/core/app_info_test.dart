import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/app_info.dart';

void main() {
  test('the listing title fits the stores', () {
    expect(AppInfo.listingTitle, 'Perch: Universal TV Remote');
    // Google Play and the App Store both cap the title at 30 characters.
    expect(AppInfo.listingTitle.length, lessThanOrEqualTo(30));
  });

  test('store metadata and the macOS window use the same title', () {
    for (final path in [
      'fastlane/metadata/android/en-US/title.txt',
      'fastlane/metadata/ios/en-US/name.txt',
    ]) {
      expect(
        File(path).readAsStringSync().trim(),
        AppInfo.listingTitle,
        reason: path,
      );
    }
    expect(
      File('macos/Runner/Base.lproj/MainMenu.xib').readAsStringSync(),
      contains('<window title="${AppInfo.listingTitle}"'),
    );
  });
}
