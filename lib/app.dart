import 'package:flutter/material.dart';

import 'core/app_info.dart';
import 'core/settings/perch_settings_scope.dart';
import 'core/theme/perch_theme.dart';
import 'data/device_repository.dart';
import 'data/settings_controller.dart';
import 'features/devices/devices_screen.dart';

class PerchApp extends StatelessWidget {
  const PerchApp({super.key, required this.repository, required this.settings});

  final DeviceRepository repository;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return PerchSettingsScope(
      controller: settings,
      child: MaterialApp(
        title: AppInfo.listingTitle,
        debugShowCheckedModeBanner: false,
        theme: PerchTheme.dark(),
        home: DevicesScreen(repository: repository),
      ),
    );
  }
}
