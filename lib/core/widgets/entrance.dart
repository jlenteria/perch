import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fades, lifts and optionally grows its child on the first build.
///
/// [index] staggers siblings: each step waits a little longer, so a page's
/// sections cascade in rather than appearing at once. The animation is driven
/// by a [TweenAnimationBuilder] whose target never changes, so later rebuilds
/// (a scan finding another TV, a status chip updating) do not replay it.
///
/// Skipped entirely when the platform asks for reduced motion.
class Entrance extends StatelessWidget {
  const Entrance({
    super.key,
    required this.child,
    this.index = 0,
    this.lift = 16,
    this.scale = 1,
  });

  static const _duration = Duration(milliseconds: 420);
  static const _step = Duration(milliseconds: 55);

  /// Beyond this many steps everything enters together, so a long page never
  /// makes its last section wait.
  static const _maxSteps = 8;

  final Widget child;
  final int index;
  final double lift;

  /// Starting scale, e.g. 0.92 for a control that should grow into place.
  final double scale;

  /// Wraps each of [children] in an [Entrance] that waits one step longer than
  /// the one before. Keyed children keep their animation state when siblings
  /// are added or removed, so give dynamic items (a TV in a list) a key.
  static List<Widget> stagger(List<Widget> children, {int startIndex = 0}) => [
    for (final (i, child) in children.indexed)
      Entrance(
        key: child.key == null ? null : ValueKey(child.key),
        index: startIndex + i,
        child: child,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;

    final delay = _step * math.min(index, _maxSteps);
    final total = delay + _duration;
    final start = delay.inMicroseconds / total.inMicroseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, lift * (1 - value)),
          child: scale == 1
              ? child
              : Transform.scale(
                  scale: scale + (1 - scale) * value,
                  child: child,
                ),
        ),
      ),
      child: child,
    );
  }
}
