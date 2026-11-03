import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/tv_controller.dart';
import 'package:perch/features/remote/remote_screen.dart';
import 'package:provider/provider.dart';

/// Stands in for the device list's view model, which a remote session reports
/// its status to.
class _StatusSink extends ChangeNotifier {
  final statuses = <ConnectionStatus>[];

  void report(ConnectionStatus status) {
    statuses.add(status);
    notifyListeners();
  }
}

void main() {
  // Nothing listens on this port, so the session fails fast instead of leaving
  // a timer behind when the test ends.
  const device = TvDevice(
    name: 'Test TV',
    host: '127.0.0.1',
    platform: TvPlatform.roku,
  );

  testWidgets('the first connect is not reported during the build it starts', (
    tester,
  ) async {
    final sink = _StatusSink();
    await tester.pumpWidget(
      MaterialApp(
        // The consumer subscribes while building the remote screen, so a
        // notification from the view model's constructor lands mid-build.
        home: ChangeNotifierProvider<_StatusSink>.value(
          value: sink,
          child: Consumer<_StatusSink>(
            builder: (context, _, _) =>
                RemoteScreen(device: device, onStatusChanged: sink.report),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(sink.statuses, isNotEmpty);
  });
}
