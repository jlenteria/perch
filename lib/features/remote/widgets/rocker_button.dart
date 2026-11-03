import 'package:flutter/material.dart';

import '../../../core/theme/perch_theme.dart';
import 'remote_button.dart';

/// Vertical up/down pill used for volume and channel.
class RockerButton extends StatelessWidget {
  const RockerButton({
    super.key,
    required this.label,
    required this.upIcon,
    required this.downIcon,
    required this.onUp,
    required this.onDown,
    this.upTooltip,
    this.downTooltip,
    this.dimmed = false,
    this.width = 66,
    this.height = 168,
  });

  final String label;
  final IconData upIcon;
  final IconData downIcon;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final String? upTooltip;
  final String? downTooltip;
  final bool dimmed;

  /// Overall size of the pill. It shrinks on a narrow window; the keys inside
  /// follow [width].
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final narrow = width < 66;
    final keyWidth = width - 10;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.4 : 1,
      child: Container(
        width: width,
        height: height,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: PerchColors.card,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: PerchColors.border),
          boxShadow: PerchStyle.tactileShadow,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RemoteButton(
              icon: upIcon,
              tooltip: upTooltip ?? '$label up',
              width: keyWidth,
              height: 54,
              style: RemoteButtonStyle.flat,
              repeatOnHold: true,
              onPressed: onUp,
            ),
            Text(
              label,
              style: PerchStyle.eyebrow.copyWith(
                fontSize: narrow ? 10 : 11.5,
                letterSpacing: narrow ? 1.2 : 1.8,
              ),
            ),
            RemoteButton(
              icon: downIcon,
              tooltip: downTooltip ?? '$label down',
              width: keyWidth,
              height: 54,
              style: RemoteButtonStyle.flat,
              repeatOnHold: true,
              onPressed: onDown,
            ),
          ],
        ),
      ),
    );
  }
}
