import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/device_repository.dart';
import 'data/settings_controller.dart';
import 'data/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicences();
  // Read once, before the first frame, so the remote never starts with the
  // wrong feedback setting and "open last TV" can decide before the list shows.
  final settingsStore = SettingsRepository();
  final settings = await settingsStore.load();
  runApp(
    PerchApp(
      repository: DeviceRepository(),
      settings: SettingsController(initial: settings, store: settingsStore),
    ),
  );
}

/// The bundled typefaces are SIL OFL, which asks for the licence to travel
/// with the font; this lists them on the licences page next to the packages.
void _registerFontLicences() {
  const fonts = {
    'Manrope': 'assets/fonts/OFL-Manrope.txt',
    'Hanken Grotesk': 'assets/fonts/OFL-HankenGrotesk.txt',
    'JetBrains Mono': 'assets/fonts/OFL-JetBrainsMono.txt',
  };
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: name, value: asset) in fonts.entries) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString(asset));
    }
  });
}
