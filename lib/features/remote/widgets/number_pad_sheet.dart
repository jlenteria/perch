import 'package:flutter/material.dart';

import '../../../core/models/remote_key.dart';
import '../../../core/theme/perch_motion.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/widgets/entrance.dart';
import 'remote_button.dart';

/// Number pad overlay. The sheet itself is dismissed with its close button,
/// by tapping outside it, or with the system Back gesture; none of those send
/// a key to the TV.
Future<void> showNumberPadSheet(
  BuildContext context, {
  required ValueChanged<RemoteKey> onKey,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    sheetAnimationStyle: perchSheetAnimation,
    isScrollControlled: true,
    builder: (_) => _NumberPad(onKey: onKey),
  );
}

class _NumberPad extends StatelessWidget {
  const _NumberPad({required this.onKey});

  final ValueChanged<RemoteKey> onKey;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Number pad',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Sends digits for channel entry on Live TV.',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  // Tiles must stay at least as tall as the 60px keys, or the
                  // grid clips the bottom row off.
                  childAspectRatio: 1.55,
                  children: Entrance.stagger([
                    for (var n = 1; n <= 9; n++)
                      _key(
                        label: '$n',
                        onPressed: () => onKey(RemoteKey.digit(n)),
                      ),
                    _key(
                      icon: Icons.info_outline_rounded,
                      tooltip: 'Info',
                      onPressed: () => onKey(RemoteKey.info),
                    ),
                    _key(label: '0', onPressed: () => onKey(RemoteKey.num0)),
                    _key(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      color: PerchColors.textMuted,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _key({
    String? label,
    IconData? icon,
    String? tooltip,
    Color? color,
    required VoidCallback onPressed,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) => RemoteButton(
        label: label,
        icon: icon,
        tooltip: tooltip,
        iconColor: color,
        width: constraints.maxWidth,
        height: 60,
        onPressed: onPressed,
      ),
    );
  }
}
