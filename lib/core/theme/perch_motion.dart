import 'package:flutter/material.dart';

/// Page transition: the incoming page fades in while rising slightly, and the
/// page beneath recedes a touch, so moving between the list and a remote feels
/// like stepping closer rather than sliding sideways.
class PerchPageTransitionsBuilder extends PageTransitionsBuilder {
  const PerchPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 380);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 280);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final cover = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.55,
        end: 1,
      ).animate(ReverseAnimation(cover)),
      child: ScaleTransition(
        scale: Tween<double>(begin: 1, end: 0.96).animate(cover),
        child: FadeTransition(
          opacity: enter,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(enter),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Opens a dialog that scales up out of a dimmed backdrop, instead of the
/// plain fade of [showDialog].
Future<T?> showPerchDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0xB3000000),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (context, animation, _, child) {
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Timing for bottom sheets: a quick settle up, a quicker exit.
const perchSheetAnimation = AnimationStyle(
  duration: Duration(milliseconds: 360),
  reverseDuration: Duration(milliseconds: 240),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
);
