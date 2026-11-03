import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/core/tv_controller.dart';
import 'package:perch/features/remote/widgets/connection_indicator.dart';

const _failure = TvUnreachableException('10.0.0.9');

Future<void> pumpBanner(
  WidgetTester tester,
  ConnectionStatus status, {
  bool isRetrying = false,
  TvException? error,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ConnectionBanner(
          status: status,
          error: error,
          isRetrying: isRetrying,
          onRetry: () {},
        ),
      ),
    ),
  );
  // Nothing in the banner pulses, so the crossfade is all there is to wait for.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a first attempt says nothing above the keys', (tester) async {
    await pumpBanner(tester, ConnectionStatus.connecting);

    expect(find.byKey(const ValueKey('quiet')), findsOneWidget);
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets('a failure explains itself and offers Retry', (tester) async {
    await pumpBanner(tester, ConnectionStatus.failed, error: _failure);

    expect(find.text('TV not responding'), findsOneWidget);
    expect(
      find.textContaining("Couldn't reach the TV at 10.0.0.9"),
      findsOneWidget,
    );
    final retry = find.ancestor(
      of: find.text('Retry'),
      matching: find.byType(TextButton),
    );
    expect(tester.widget<TextButton>(retry).onPressed, isNotNull);
  });

  testWidgets('retrying keeps the failure on screen, reworded', (tester) async {
    // Failed, then the user tapped Retry: the same slot now reports the attempt
    // instead of collapsing and leaving the keys to slide up.
    await pumpBanner(tester, ConnectionStatus.failed, error: _failure);
    final failedHeight = tester
        .getSize(find.byKey(const ValueKey('failed')))
        .height;
    await pumpBanner(
      tester,
      ConnectionStatus.connecting,
      isRetrying: true,
      error: _failure,
    );

    expect(
      find.byKey(const ValueKey('failed')),
      findsOneWidget,
      reason: 'the banner stays in its slot instead of being replaced',
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('failed'))).height,
      failedHeight,
      reason: 'a retry must not shove the keypad it sits above',
    );
    expect(find.text('Reconnecting'), findsOneWidget);
    expect(
      find.textContaining("Couldn't reach the TV at 10.0.0.9"),
      findsOneWidget,
      reason: 'what it is retrying stays readable',
    );
    final retrying = find.ancestor(
      of: find.text('Retrying…'),
      matching: find.byType(TextButton),
    );
    expect(
      tester.widget<TextButton>(retrying).onPressed,
      isNull,
      reason: 'a tap now belongs to the attempt already running',
    );
  });

  testWidgets('a clean drop is not narrated by the banner', (tester) async {
    // Nothing failed, so there is no explanation to keep. The word lives in the
    // footer chip instead, which reserves its own height.
    await pumpBanner(
      tester,
      ConnectionStatus.connecting,
      isRetrying: true,
      error: null,
    );

    expect(find.byKey(const ValueKey('quiet')), findsOneWidget);
    expect(find.text('Reconnecting'), findsNothing);
  });

  testWidgets('a pairing prompt outranks a retrying connection', (
    tester,
  ) async {
    await pumpBanner(
      tester,
      ConnectionStatus.pairing,
      isRetrying: true,
      error: _failure,
    );

    expect(find.text('Check your TV'), findsOneWidget);
    expect(find.text('Reconnecting'), findsNothing);
  });

  test('only a re-attempt of a live connection is worth renaming', () {
    expect(statusLabel(ConnectionStatus.connecting), 'Connecting');
    expect(
      statusLabel(ConnectionStatus.connecting, retrying: true),
      'Reconnecting',
    );
    expect(
      statusLabel(ConnectionStatus.failed, retrying: true),
      'Connection failed',
      reason: 'retrying only describes an attempt that is running',
    );
  });

  testWidgets('the chip says which kind of attempt is running', (tester) async {
    Future<void> show({required bool retrying}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            // The remote passes a retry-aware label; the device list, which
            // never reconnects on its own, still passes nothing.
            body: ConnectionStatusChip(
              status: ConnectionStatus.connecting,
              label: retrying
                  ? statusLabel(ConnectionStatus.connecting, retrying: true)
                  : null,
            ),
          ),
        ),
      );
      // The dot pulses while an attempt runs, so there is no settled frame to
      // wait for; a fixed pump lets the label crossfade finish.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await show(retrying: false);
    expect(find.text('Connecting'), findsOneWidget);

    await show(retrying: true);
    expect(find.text('Reconnecting'), findsOneWidget);
  });
}
