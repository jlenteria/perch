import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/errors/tv_exception.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/models/tv_device.dart';
import '../../core/models/tv_source.dart';
import '../../core/tv_controller.dart';
import '../../core/widgets/perch_notice.dart';
import '../../platforms/platform_registry.dart';

/// State for [RemoteScreen]: the live session with one TV.
///
/// The screen itself is stateless; everything that outlives a frame - the
/// transport, its status and the reconnect-on-resume behaviour - lives here and
/// is disposed with the route.
class RemoteScreenViewModel extends ChangeNotifier with WidgetsBindingObserver {
  RemoteScreenViewModel({
    required TvDevice device,
    ValueChanged<TvDevice>? onDeviceChanged,
    this.onStatusChanged,
    required this.onMessage,
    Future<String?> Function()? requestPairingCode,
  }) : _tv = PlatformRegistry.createController(device) {
    _tv
      ..onDeviceChanged = onDeviceChanged
      ..pairingCodeProvider = requestPairingCode;
    _tv.status.addListener(_onStatusChanged);
    WidgetsBinding.instance.addObserver(this);
    // Connecting here would notify listeners while this route is still being
    // built, which Flutter rejects, so the first attempt waits for the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => connect());
  }

  final TvController _tv;
  final ValueChanged<ConnectionStatus>? onStatusChanged;

  /// Tells the user why an action did not happen, e.g. a button this platform
  /// does not have.
  final ValueChanged<PerchNotice> onMessage;
  bool _disposed = false;

  TvDevice get device => _tv.device;
  ConnectionStatus get status => _tv.status.value;
  TvException? get error => _tv.error;
  bool get isConnected => _tv.isConnected;

  /// Whether an attempt to reach the TV is running, so the screen can refuse a
  /// second one.
  bool get isConnecting => _tv.isConnecting;

  /// Whether the running attempt is a re-attempt — after a drop, a failure, the
  /// app coming back to the foreground, or the key press that re-opened the
  /// link — so the screen can say so instead of "Connecting".
  bool get isRetrying => _tv.isRetrying;

  bool get supportsSources => _tv.supportsSources;

  /// Whether the platform has [key], so the remote can fade the ones it lacks.
  bool supportsKey(RemoteKey key) => _tv.supportsKey(key);

  bool supportsApp(TvApp app) => _tv.supportsApp(app);

  /// Sends [key], reporting anything the TV could not do instead of letting it
  /// fail silently.
  Future<void> sendKey(RemoteKey key) => _run(() => _tv.sendKey(key));

  /// Opens [app] on the TV. Launches give no visible feedback on the phone,
  /// so a successful request is confirmed in a message.
  Future<void> openApp(TvApp app) async {
    if (await _run(() => _tv.openApp(app))) {
      onMessage(
        PerchNotice(
          title: 'Opening ${app.label}',
          message:
              'Sent to ${device.name}. It can take a few seconds to appear.',
          tone: NoticeTone.success,
        ),
      );
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on TvException catch (e) {
      onMessage(PerchNotice.error(e));
      return false;
    }
  }

  Future<List<TvSource>> fetchSources() => _tv.fetchSources();

  Future<void> selectSource(TvSource source) => _tv.selectSource(source);

  /// The first attempt is scheduled after the frame that built this screen, so
  /// it can outlive a fast pop.
  Future<void> connect() => _disposed ? Future.value() : _tv.connect();

  /// Drops the transport and reconnects, for when the TV has moved or a
  /// credential went stale.
  Future<void> reconnect() async {
    await _tv.disconnect();
    await _tv.connect();
  }

  void _onStatusChanged() {
    onStatusChanged?.call(_tv.status.value);
    _notify();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_tv.isConnected) {
      unawaited(connect());
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _tv.status.removeListener(_onStatusChanged);
    unawaited(_tv.dispose());
    super.dispose();
  }
}
