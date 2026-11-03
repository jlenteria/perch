import 'package:flutter/foundation.dart';

import '../../core/app_info.dart';

/// State for [AboutScreen]: the version, which the platform package plugin
/// resolves asynchronously.
class AboutScreenViewModel extends ChangeNotifier {
  AppInfo? _info;
  bool _disposed = false;

  /// Null until [load] completes; the page shows a placeholder instead.
  AppInfo? get info => _info;

  String get versionLabel => switch (_info) {
    null => '…',
    final info => 'Version ${info.displayVersion}',
  };

  Future<void> load() async {
    final info = await AppInfo.load();
    if (_disposed) return;
    _info = info;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
