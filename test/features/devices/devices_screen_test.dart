import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/widgets/pressable.dart';
import 'package:perch/data/device_repository.dart';
import 'package:perch/discovery/network_scanner.dart';
import 'package:perch/features/devices/devices_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A scan that runs until the test lets it finish, or fails on demand.
class _ControlledScanner extends NetworkScanner {
  _ControlledScanner(this.finish, {this.error});

  final Completer<void> finish;
  final Object? error;

  @override
  Future<List<TvDevice>> scan({
    void Function(TvDevice device)? onFound,
    void Function(double progress)? onProgress,
  }) async {
    if (error case final error?) throw error;
    onProgress?.call(0.3);
    await finish.future;
    onProgress?.call(1);
    return const [];
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, NetworkScanner Function() scanner) {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        home: DevicesScreen(
          repository: DeviceRepository(),
          scannerFactory: scanner,
        ),
      ),
    );
  }

  Pressable pressable(WidgetTester tester, String label) => tester.widget(
    find.ancestor(of: find.text(label), matching: find.byType(Pressable)).first,
  );

  Pressable addButton(WidgetTester tester) => tester.widget(
    find.ancestor(
      of: find.byIcon(Icons.add_rounded).first,
      matching: find.byType(Pressable),
    ),
  );

  testWidgets('only Stop scan stays clickable while scanning', (tester) async {
    final finish = Completer<void>();
    await open(tester, () => _ControlledScanner(finish));
    // An empty library scans on its own.
    await tester.pump();
    await tester.pump();

    expect(find.text('Stop scan'), findsOneWidget);
    expect(pressable(tester, 'Stop scan').onPressed, isNotNull);
    expect(addButton(tester).onPressed, isNull);
    expect(find.textContaining('Other actions are paused'), findsOneWidget);

    finish.complete();
    await tester.pumpAndSettle();

    expect(find.text('Scan network'), findsOneWidget);
    expect(addButton(tester).onPressed, isNotNull);
  });

  testWidgets('a failed scan explains itself with a headline', (tester) async {
    await open(
      tester,
      () => _ControlledScanner(
        Completer<void>(),
        error: const NoLocalNetworkException(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not connected to Wi-Fi'), findsOneWidget);
    expect(find.textContaining('Join the same Wi-Fi'), findsOneWidget);
  });
}
