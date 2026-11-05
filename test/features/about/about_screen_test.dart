import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/app_info.dart';
import 'package:perch/core/models/tv_platform.dart';
import 'package:perch/features/about/about_screen.dart';
import 'package:perch/features/support/support_screen.dart';
import 'package:perch/platforms/platform_ports.dart';

void main() {
  /// The default 800x600 test window cuts the About page off; use a tall one
  /// so every section is built by the lazy ListView.
  void useTallWindow(WidgetTester tester) {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('lists every supported TV platform', (tester) async {
    useTallWindow(tester);
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    for (final platform in TvPlatform.values) {
      expect(find.text(platform.label), findsOneWidget, reason: platform.label);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('documents the ports used by each platform', (tester) async {
    useTallWindow(tester);
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    // VIDAA's card starts expanded; the others open on tap.
    for (final port in PlatformPorts.forPlatform(TvPlatform.vidaa)) {
      expect(
        find.text('${port.protocol}/${port.port}'),
        findsOneWidget,
        reason: port.label,
      );
      expect(find.text(port.service), findsOneWidget, reason: port.label);
    }

    await tester.tap(find.text(TvPlatform.roku.label));
    await tester.pumpAndSettle();
    for (final port in PlatformPorts.forPlatform(TvPlatform.roku)) {
      expect(find.text(port.service), findsOneWidget, reason: port.label);
    }
  });

  testWidgets('lists each brand under the platform it uses', (tester) async {
    useTallWindow(tester);
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(TvPlatform.androidTv.label));
    await tester.pumpAndSettle();
    expect(find.text('Known brands: Haier'), findsOneWidget);

    await tester.ensureVisible(find.text(TvPlatform.eshare.label));
    await tester.tap(find.text(TvPlatform.eshare.label));
    await tester.pumpAndSettle();
    expect(find.text('Known brands: Smart TV'), findsOneWidget);
  });

  testWidgets('shows the support email and copies it', (tester) async {
    useTallWindow(tester);

    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    expect(find.text(AppInfo.supportEmail), findsOneWidget);

    final tile = tester.widget<ListTile>(
      find.ancestor(
        of: find.text(AppInfo.supportEmail),
        matching: find.byType(ListTile),
      ),
    );
    tile.onTap!();
    await tester.pumpAndSettle();

    expect(copied, AppInfo.supportEmail);
    expect(find.text('Email address copied'), findsOneWidget);
  });

  testWidgets('navigates to support', (tester) async {
    useTallWindow(tester);
    await tester.pumpWidget(const MaterialApp(home: AboutScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Support the project'));
    await tester.pumpAndSettle();

    expect(find.byType(SupportScreen), findsOneWidget);
  });
}
