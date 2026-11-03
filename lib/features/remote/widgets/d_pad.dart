import 'package:flutter/material.dart';

import '../../../core/models/remote_key.dart';
import '../../../core/theme/perch_theme.dart';
import 'remote_button.dart';

/// Directional ring with OK in the middle.
class DPad extends StatelessWidget {
  const DPad({super.key, required this.onKey, this.size = 248});

  final ValueChanged<RemoteKey> onKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(0, -0.3),
            radius: 0.75,
            colors: [Color(0xFF252C3C), Color(0xFF171C26)],
          ),
          border: Border.all(color: PerchColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x8C000000),
              blurRadius: 32,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            _arrow(
              const Alignment(0, -0.9),
              Icons.keyboard_arrow_up_rounded,
              RemoteKey.up,
            ),
            _arrow(
              const Alignment(0, 0.9),
              Icons.keyboard_arrow_down_rounded,
              RemoteKey.down,
            ),
            _arrow(
              const Alignment(-0.9, 0),
              Icons.keyboard_arrow_left_rounded,
              RemoteKey.left,
            ),
            _arrow(
              const Alignment(0.9, 0),
              Icons.keyboard_arrow_right_rounded,
              RemoteKey.right,
            ),
            RemoteButton(
              label: 'OK',
              tooltip: 'OK',
              size: size * 0.33,
              circle: true,
              style: RemoteButtonStyle.accent,
              onPressed: () => onKey(RemoteKey.ok),
            ),
          ],
        ),
      ),
    );
  }

  Widget _arrow(Alignment alignment, IconData icon, RemoteKey key) {
    return Align(
      alignment: alignment,
      child: RemoteButton(
        icon: icon,
        tooltip: key.label,
        size: size * 0.24,
        circle: true,
        style: RemoteButtonStyle.flat,
        iconColor: PerchColors.textBody,
        repeatOnHold: true,
        onPressed: () => onKey(key),
      ),
    );
  }
}
