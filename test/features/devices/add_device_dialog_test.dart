import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_brand.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/features/devices/widgets/add_device_dialog.dart';
import 'package:perch/features/devices/widgets/network_note.dart';

void main() {
  const device = TvDevice(
    name: 'Detected',
    host: '192.168.1.20',
    platform: TvPlatform.vidaa,
  );

  Widget harness(void Function(TvDevice?) onResult) => MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async => onResult(
              await showAddDeviceDialog(context, detect: (_) async => device),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );

  testWidgets('renders without overflow in a small window', (tester) async {
    tester.view.physicalSize = const Size(420, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(harness((_) {}));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Add a TV'), findsOneWidget);
    expect(find.text(NetworkNote.message), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rejects an invalid IP address', (tester) async {
    await tester.pumpWidget(harness((_) {}));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '999.1.1');
    await tester.tap(find.text('Add TV'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Enter a valid IP address'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adds a TV by auto-detecting its platform', (tester) async {
    TvDevice? added;
    await tester.pumpWidget(harness((device) => added = device));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '192.168.1.20');
    await tester.tap(find.text('Add TV'));
    await tester.pumpAndSettle();

    expect(added, device);
  });

  testWidgets('adds a Haier TV from the brand shortcut', (tester) async {
    TvDevice? added;
    await tester.pumpWidget(harness((device) => added = device));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '192.168.1.21');
    await tester.ensureVisible(find.text('Haier'));
    await tester.tap(find.text('Haier'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add TV'));
    await tester.pumpAndSettle();

    expect(added?.platform, TvPlatform.androidTv);
    expect(added?.brand, TvBrand.haier);
    expect(added?.name, 'Haier TV');
  });

  testWidgets('adds a generic Smart TV as EShare', (tester) async {
    TvDevice? added;
    await tester.pumpWidget(harness((device) => added = device));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '192.168.1.22');
    await tester.ensureVisible(find.text('Smart TV'));
    await tester.tap(find.text('Smart TV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add TV'));
    await tester.pumpAndSettle();

    expect(added?.platform, TvPlatform.eshare);
    expect(added?.brand, TvBrand.smartTv);
  });
}
