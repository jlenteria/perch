import 'package:flutter/material.dart';

import '../../../core/layout/perch_layout.dart';
import '../../../core/theme/perch_motion.dart';
import '../../../core/theme/perch_theme.dart';

/// Asks before the Power key is sent. It is the one button that ends a working
/// session, and a TV that is off usually cannot be switched back on over the
/// network, so the cost of a mis-tap is getting up off the sofa.
///
/// Resolves to true only when the user confirms.
Future<bool> showPowerOffDialog(
  BuildContext context, {
  required String tvName,
}) async {
  final confirmed = await showPerchDialog<bool>(
    context: context,
    builder: (_) => _PowerOffDialog(tvName: tvName),
  );
  return confirmed ?? false;
}

class _PowerOffDialog extends StatelessWidget {
  const _PowerOffDialog({required this.tvName});

  final String tvName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pad = PerchLayout.dialogPadding(context);
    return AlertDialog(
      insetPadding: PerchLayout.dialogInsets(context),
      scrollable: true,
      titlePadding: EdgeInsets.fromLTRB(pad, 20, pad, 0),
      contentPadding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
      actionsPadding: EdgeInsets.fromLTRB(pad, 0, pad, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: PerchColors.danger.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: PerchColors.danger.withValues(alpha: 0.3),
              ),
              boxShadow: [
                BoxShadow(
                  color: PerchColors.danger.withValues(alpha: 0.25),
                  blurRadius: 18,
                ),
              ],
            ),
            child: const Icon(
              Icons.power_settings_new_rounded,
              color: PerchColors.dangerSoft,
              size: 30,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Turn off $tvName?',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Most TVs cannot be switched back on over the network, so you will '
            'need the set itself or its own remote to wake it again.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: PerchColors.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.power_settings_new_rounded, size: 18),
          label: const Text('Power off'),
          style: FilledButton.styleFrom(
            backgroundColor: PerchColors.powerDeep,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
