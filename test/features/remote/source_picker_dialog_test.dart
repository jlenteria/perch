import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/errors/tv_exception.dart';
import 'package:perch/core/models/tv_source.dart';
import 'package:perch/features/remote/widgets/source_picker.dart';

void main() {
  const sources = [
    TvSource(id: '1', name: 'Live TV'),
    TvSource(id: '3', name: 'HDMI 3'),
    TvSource(id: '7', name: 'AV'),
  ];

  Widget harness({
    required SourceLoader load,
    SourceSelector select = _nothing,
  }) => MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () =>
                showSourcePickerDialog(context, load: load, select: select),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  Future<void> openPicker(
    WidgetTester tester, {
    Size? window,
    required SourceLoader load,
    SourceSelector select = _nothing,
  }) async {
    if (window case final size?) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    await tester.pumpWidget(harness(load: load, select: select));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('fetches and lists the inputs the TV reports', (tester) async {
    var loads = 0;
    await openPicker(
      tester,
      load: () async {
        loads++;
        return sources;
      },
    );

    expect(loads, 1);
    expect(find.text('Select input'), findsOneWidget);
    expect(find.text('HDMI 3'), findsOneWidget);
    for (final source in sources) {
      expect(find.byKey(ValueKey('source-${source.id}')), findsOneWidget);
    }
  });

  testWidgets('every input fits in a short window', (tester) async {
    await openPicker(
      tester,
      window: const Size(420, 320),
      load: () async => sources,
    );

    for (final source in sources) {
      expect(find.text(source.name), findsOneWidget, reason: source.name);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping an input selects it and closes the dialog', (
    tester,
  ) async {
    final selected = <TvSource>[];
    await openPicker(
      tester,
      load: () async => sources,
      select: (source) async => selected.add(source),
    );

    await tester.tap(find.text('HDMI 3'));
    await tester.pumpAndSettle();

    expect(selected, [const TvSource(id: '3', name: 'HDMI 3')]);
    expect(find.text('Select input'), findsNothing);
  });

  testWidgets('says so when the TV reports no inputs', (tester) async {
    await openPicker(tester, load: () async => const []);

    expect(find.text('The TV did not report any inputs.'), findsOneWidget);
  });

  testWidgets('a failed fetch shows the reason and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    await openPicker(
      tester,
      load: () async {
        attempts++;
        if (attempts == 1) {
          throw const TvProtocolException('The TV did not answer.');
        }
        return sources;
      },
    );

    expect(find.text('The TV did not answer.'), findsOneWidget);
    expect(find.text('HDMI 3'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('The TV did not answer.'), findsNothing);
    expect(find.text('HDMI 3'), findsOneWidget);
  });

  testWidgets('a failed switch keeps the dialog open', (tester) async {
    await openPicker(
      tester,
      load: () async => sources,
      select: (_) async => throw const TvUnsupportedException('Input is busy'),
    );

    await tester.tap(find.text('AV'));
    await tester.pumpAndSettle();

    expect(find.text('Input is busy'), findsOneWidget);
    expect(find.text('Select input'), findsOneWidget);
    expect(find.text('Retry'), findsNothing, reason: 'tap another input');
  });
}

Future<void> _nothing(TvSource source) async {}
