import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/features/remote/widgets/power_off_dialog.dart';

void main() {
  late bool? answer;

  Future<void> openDialog(WidgetTester tester, {Size? window}) async {
    answer = null;
    if (window case final size?) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async => answer = await showPowerOffDialog(
                  context,
                  tvName: 'Devant TV',
                ),
                child: const Text('power'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('power'));
    await tester.pumpAndSettle();
  }

  testWidgets('it names the TV and waits for an answer', (tester) async {
    await openDialog(tester);

    expect(find.text('Turn off Devant TV?'), findsOneWidget);
    expect(find.text('Power off'), findsOneWidget);
    // Nothing is sent while the dialog is still up.
    expect(answer, isNull);
  });

  testWidgets('canceling answers no', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(answer, isFalse);
    expect(find.text('Turn off Devant TV?'), findsNothing);
  });

  testWidgets('confirming answers yes', (tester) async {
    await openDialog(tester);
    await tester.tap(find.text('Power off'));
    await tester.pumpAndSettle();

    expect(answer, isTrue);
  });

  testWidgets('it survives a short window', (tester) async {
    await openDialog(tester, window: const Size(420, 320));

    expect(tester.takeException(), isNull);
    expect(find.text('Power off'), findsOneWidget);
  });
}
