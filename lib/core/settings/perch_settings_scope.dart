import 'package:flutter/widgets.dart';

import '../../data/settings_controller.dart';

/// Makes the app's preferences available to any screen without threading them
/// through every constructor.
///
/// [maybeOf] subscribes to changes; [read] is for event handlers, which only
/// need the value at the moment the user acts.
class PerchSettingsScope extends InheritedNotifier<SettingsController> {
  const PerchSettingsScope({
    super.key,
    required SettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static SettingsController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PerchSettingsScope>()
      ?.notifier;

  static SettingsController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PerchSettingsScope>()?.notifier;
}
