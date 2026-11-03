import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/remote_key.dart';
import 'package:perch/features/remote/widgets/number_pad_sheet.dart';

void main() {
  Widget harness(List<RemoteKey> sent) => MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => showNumberPadSheet(context, onKey: sent.add),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  Future<List<RemoteKey>> openPad(WidgetTester tester, {Size? window}) async {
    if (window != null) {
      tester.view.physicalSize = window;
      addTearDown(tester.view.reset);
    }
    tester.view.devicePixelRatio = 1;
    final sent = <RemoteKey>[];
    await tester.pumpWidget(harness(sent));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return sent;
  }

  testWidgets('every button is built in a short window', (tester) async {
    await openPad(tester, window: const Size(420, 320));

    for (var n = 0; n <= 9; n++) {
      expect(find.text('$n'), findsOneWidget, reason: '$n is missing');
    }
    expect(find.byTooltip('Info'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('close button dismisses the pad without sending a key', (
    tester,
  ) async {
    final sent = await openPad(tester, window: const Size(390, 844));
    await tester.ensureVisible(find.byTooltip('Close'));

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(sent, isEmpty);
    expect(find.text('7'), findsNothing);
  });

  testWidgets('digits are sent and the pad stays open', (tester) async {
    final sent = await openPad(tester, window: const Size(390, 844));

    await tester.ensureVisible(find.text('7'));
    await tester.tap(find.text('7'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('0'));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();

    expect(sent, [RemoteKey.num7, RemoteKey.num0]);
    expect(find.text('7'), findsOneWidget);
  });
}
