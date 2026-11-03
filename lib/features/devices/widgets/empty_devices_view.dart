import 'package:flutter/material.dart';

import '../../../core/theme/perch_theme.dart';

class EmptyDevicesView extends StatelessWidget {
  const EmptyDevicesView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: PerchStyle.card(color: PerchColors.surface),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: PerchColors.card,
              shape: BoxShape.circle,
              border: Border.all(color: PerchColors.border),
            ),
            child: const Icon(
              Icons.tv_off_rounded,
              size: 28,
              color: PerchColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text('No TVs yet', style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            'Scan the network to find TVs that are switched on, or add one by '
            'its IP address.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: PerchColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
