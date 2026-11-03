import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../core/theme/perch_theme.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/pressable.dart';

/// Where users can support the project straight from their wallet.
///
/// The QR leads to a person-to-person transfer in the user's own banking app.
/// Nothing is unlocked and no account is needed.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const qrAsset = 'assets/support_qr.jpg';

  static const _pink = Color(0xFFF472B6);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Support ${AppInfo.name}'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: CircleIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
        leadingWidth: 64,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: Entrance.stagger([
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: _pink.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(color: _pink.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: _pink.withValues(alpha: 0.2),
                          blurRadius: 24,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      size: 28,
                      color: _pink,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '${AppInfo.name} is free, with no ads and no accounts. '
                  'Every remote and every feature is available to everyone. If you would like to, '
                  'you can send an optional, voluntary tip directly to the developer. '
                  'It unlocks nothing and gives no rewards.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: PerchColors.textMuted,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: PerchStyle.card(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              qrAsset,
                              width: 240,
                              fit: BoxFit.contain,
                              semanticLabel: 'QR code for a voluntary tip',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Scan with any QR Ph app. This is a direct person-to-person transfer '
                        'to the developer, not a purchase.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Never required. Thank you for using ${AppInfo.name}!',
                  textAlign: TextAlign.center,
                  style: text.labelMedium?.copyWith(
                    color: PerchColors.textMuted,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
