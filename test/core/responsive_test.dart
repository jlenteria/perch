import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/tv_device.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/core/models/tv_source.dart';
import 'package:perch/core/theme/perch_theme.dart';
import 'package:perch/data/device_repository.dart';
import 'package:perch/features/about/about_screen.dart';
import 'package:perch/features/devices/devices_screen.dart';
import 'package:perch/features/devices/widgets/add_device_dialog.dart';
import 'package:perch/features/devices/widgets/device_tile.dart';
import 'package:perch/features/devices/widgets/rename_device_dialog.dart';
import 'package:perch/features/remote/remote_screen.dart';
import 'package:perch/features/remote/widgets/number_pad_sheet.dart';
import 'package:perch/features/remote/widgets/pairing_code_dialog.dart';
import 'package:perch/features/remote/widgets/power_off_dialog.dart';
import 'package:perch/features/remote/widgets/source_picker.dart';
import 'package:perch/features/support/support_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The narrowest phones are 320 logical pixels wide (iPhone SE), and the
/// smallest supported macOS window is 360. Every page and dialog has to fit
/// there, at the largest text size people commonly use, without clipping.
const _sizes = [Size(320, 568), Size(360, 640), Size(568, 320)];
const _scales = [1.0, 1.5, 2.0];

const _saved = TvDevice(
  name: 'Living Room',
  host: '192.168.1.24',
  platform: TvPlatform.samsung,
  credential: 'token',
);

Future<void> _open(
  WidgetTester tester,
  Widget home, {
  required Size size,
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: PerchTheme.dark(),
        home: home,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// A page with a button that opens [show], so a dialog can be measured on its
/// own.
Widget _opener(Future<void> Function(BuildContext context) show) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => show(context),
        child: const Text('open'),
      ),
    ),
  ),
);

Future<void> _openDialog(
  WidgetTester tester,
  Future<void> Function(BuildContext context) show, {
  required Size size,
  double scale = 1,
}) async {
  await _open(tester, _opener(show), size: size, scale: scale);
  await tester.tap(find.text('open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final path in files) {
    loader.addFont(
      Future.value(ByteData.sublistView(File(path).readAsBytesSync())),
    );
  }
  await loader.load();
}

void main() {
  // Measure with the fonts people actually see; the test font is much wider
  // and would report overflows the real UI does not have.
  setUpAll(() async {
    await _loadFont('Manrope', [
      for (final weight in [500, 600, 700, 800])
        'assets/fonts/Manrope-$weight.ttf',
    ]);
    await _loadFont('Hanken Grotesk', [
      for (final weight in [400, 500, 600, 700])
        'assets/fonts/HankenGrotesk-$weight.ttf',
    ]);
    await _loadFont('JetBrains Mono', [
      for (final weight in [400, 500]) 'assets/fonts/JetBrainsMono-$weight.ttf',
    ]);
  });

  // Two TVs, so the list has content without an automatic scan.
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'devices.v1': [
        jsonEncode(_saved.toJson()),
        jsonEncode(
          const TvDevice(
            name: 'Bedroom',
            host: '192.168.1.31',
            platform: TvPlatform.roku,
          ).toJson(),
        ),
      ],
    });
  });

  test('the macOS window cannot be dragged below the supported width', () {
    final window = File(
      'macos/Runner/MainFlutterWindow.swift',
    ).readAsStringSync();
    expect(window, contains('contentMinSize'));
    expect(window, contains('width: 360'));
    expect(window, contains('height: 560'));
  });

  testWidgets('the TV actions sheet fits in landscape', (tester) async {
    await _open(
      tester,
      DevicesScreen(repository: DeviceRepository()),
      size: const Size(568, 320),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -200),
    );
    await tester.pump();
    // The top bar also has a "more" menu; take the first TV card's instead.
    await tester.tap(
      find.descendant(
        of: find.byType(DeviceTile).first,
        matching: find.byIcon(Icons.more_horiz_rounded),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.text('Open remote'), findsOneWidget);
  });

  for (final size in _sizes) {
    for (final scale in _scales) {
      final label = '${size.width.toInt()}x${size.height.toInt()} @$scale';

      testWidgets('the device list fits at $label', (tester) async {
        await _open(
          tester,
          DevicesScreen(repository: DeviceRepository()),
          size: size,
          scale: scale,
        );
        expect(tester.takeException(), isNull);

        // The cards below the network note are only laid out once scrolled
        // into view.
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -240),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Living Room'), findsOneWidget);
      });

      testWidgets('the remote fits at $label', (tester) async {
        await _open(
          tester,
          const RemoteScreen(
            device: TvDevice(
              name: 'Living Room',
              host: '127.0.0.1',
              platform: TvPlatform.roku,
            ),
          ),
          size: size,
          scale: scale,
        );
        expect(tester.takeException(), isNull);

        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -260),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('the About and Support pages fit at $label', (tester) async {
        await _open(tester, const AboutScreen(), size: size, scale: scale);
        expect(tester.takeException(), isNull);

        await _open(tester, const SupportScreen(), size: size, scale: scale);
        expect(tester.takeException(), isNull);
      });

      testWidgets('every dialog fits at $label', (tester) async {
        final dialogs = <Future<void> Function(BuildContext)>[
          (context) => showAddDeviceDialog(context, detect: (_) async => null),
          (context) =>
              showRenameDeviceDialog(context, currentName: 'Living Room'),
          (context) => showSourcePickerDialog(
            context,
            load: () async => const [
              TvSource(id: '1', name: 'HDMI 1'),
              TvSource(id: '2', name: 'Live TV', hasSignal: true),
            ],
            select: (_) async {},
            tvName: 'Living Room',
          ),
          (context) => showPairingCodeDialog(context, tvName: 'Living Room'),
          (context) => showPowerOffDialog(context, tvName: 'Living Room'),
          (context) => showNumberPadSheet(context, onKey: (_) {}),
        ];

        for (final show in dialogs) {
          await _openDialog(tester, show, size: size, scale: scale);
          expect(
            tester.takeException(),
            isNull,
            reason: 'dialog ${dialogs.indexOf(show)} at $label',
          );
          // Opening the next one replaces the whole tree, which also drops
          // this dialog and its route.
        }
      });
    }
  }
}
