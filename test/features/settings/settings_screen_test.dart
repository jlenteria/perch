import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/perch_settings.dart';
import 'package:perch/core/settings/perch_settings_scope.dart';
import 'package:perch/core/theme/perch_theme.dart';
import 'package:perch/data/settings_controller.dart';
import 'package:perch/features/about/about_screen.dart';
import 'package:perch/features/settings/settings_screen.dart';

void main() {
  late SettingsController controller;
  late bool forgotten;

  setUp(() {
    controller = SettingsController(initial: PerchSettings.defaults);
    forgotten = false;
  });

  tearDown(() => controller.dispose());

  Future<void> open(
    WidgetTester tester, {
    int tvCount = 2,
    Future<void> Function()? onForgetAll,
  }) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PerchSettingsScope(
        controller: controller,
        child: MaterialApp(
          theme: PerchTheme.dark(),
          home: SettingsScreen(
            controller: controller,
            tvCount: tvCount,
            onForgetAll:
                onForgetAll ??
                () async {
                  forgotten = true;
                },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('the remote preferences update immediately', (tester) async {
    await open(tester);

    expect(find.text('Appearance'), findsNothing);

    await tester.tap(find.text('Open last TV on launch'));
    await tester.pump();
    expect(controller.value.resumeLastTv, isTrue);
  });

  testWidgets('the repeat speed row picks a speed and stores it', (
    tester,
  ) async {
    await open(tester);

    await tester.ensureVisible(find.text('Key repeat speed'));
    await tester.tap(find.text('Key repeat speed'));
    await tester.pumpAndSettle();

    // The default is named in the row, so the dialog starts from it.
    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Repeats every 180 ms.'), findsOneWidget);

    await tester.tap(find.text('Fast'));
    await tester.pumpAndSettle();

    expect(controller.value.repeatSpeed, KeyRepeatSpeed.fast);
    expect(find.text('Key repeat speed'), findsOneWidget);
    expect(find.textContaining('Currently Fast'), findsOneWidget);
  });

  testWidgets('forgetting every TV asks first and then reports it', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(find.text('Forget all TVs'));
    await tester.tap(find.text('Forget all TVs'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Forget all TVs?'), findsOneWidget);
    expect(forgotten, isFalse);

    await tester.tap(find.text('Forget all'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(forgotten, isTrue);
    expect(find.text('All TVs forgotten'), findsOneWidget);
    expect(find.text('No saved TVs.'), findsOneWidget);
  });

  testWidgets('cancelling the confirmation changes nothing', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('Forget all TVs'));
    await tester.tap(find.text('Forget all TVs'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(forgotten, isFalse);
    expect(find.text('No saved TVs.'), findsNothing);
  });

  testWidgets('there is nothing to forget when no TV is saved', (tester) async {
    await open(tester, tvCount: 0);
    await tester.ensureVisible(find.text('Forget all TVs'));

    expect(find.text('No saved TVs.'), findsOneWidget);
    await tester.tap(find.text('Forget all TVs'));
    await tester.pump();

    expect(find.text('Forget all TVs?'), findsNothing);
  });

  testWidgets('the About row opens the About page', (tester) async {
    await open(tester);
    await tester.ensureVisible(find.text('About Perch'));
    await tester.tap(find.text('About Perch'));
    await tester.pumpAndSettle();

    expect(find.byType(AboutScreen), findsOneWidget);
  });
}
