import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch/core/models/perch_settings.dart';
import 'package:perch/core/settings/perch_settings_scope.dart';
import 'package:perch/core/widgets/perch_haptics.dart';
import 'package:perch/data/settings_controller.dart';

void main() {
  testWidgets('button feedback follows the setting', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    final controller = SettingsController(
      initial: const PerchSettings(haptics: false),
    );
    addTearDown(controller.dispose);
    late BuildContext context;
    await tester.pumpWidget(
      PerchSettingsScope(
        controller: controller,
        child: MaterialApp(
          home: Builder(
            builder: (buildContext) {
              context = buildContext;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    PerchHaptics.tap(context);
    await tester.pump();
    expect(calls, isEmpty);

    controller.setHaptics(true);
    await tester.pump();

    PerchHaptics.tap(context);
    await tester.pump();
    expect(calls, hasLength(1));
    expect(calls.single.arguments, 'HapticFeedbackType.lightImpact');
  });

  testWidgets('feedback stays on when no settings are supplied', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (buildContext) {
            context = buildContext;
            return const SizedBox();
          },
        ),
      ),
    );

    PerchHaptics.tap(context);
    await tester.pump();
    expect(calls, hasLength(1));
  });
}
