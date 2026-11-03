import 'package:flutter/material.dart';

import '../../../core/theme/perch_theme.dart';

/// Reminder that discovery and control only work inside the local network.
class NetworkNote extends StatelessWidget {
  const NetworkNote({super.key, this.detailed = false});

  static const message =
      'This device and your TV must be on the same Wi-Fi network.';

  static const _detail =
      'Perch talks to TVs directly over your local network. There is no '
      'cloud service and no account.';

  /// Adds a heading and the no-cloud explanation, for the main list.
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(detailed ? 16 : 12),
      decoration: PerchStyle.card(
        color: detailed ? PerchColors.card : PerchColors.canvas,
        radius: detailed ? PerchStyle.radiusCard : 14,
      ),
      child: Row(
        crossAxisAlignment: detailed
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Container(
            width: detailed ? 42 : 34,
            height: detailed ? 42 : 34,
            decoration: BoxDecoration(
              color: PerchColors.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(detailed ? 12 : 10),
              border: Border.all(
                color: PerchColors.primary.withValues(alpha: 0.28),
              ),
            ),
            child: Icon(
              Icons.wifi_rounded,
              size: detailed ? 21 : 18,
              color: PerchColors.primarySoft,
            ),
          ),
          SizedBox(width: detailed ? 14 : 12),
          Expanded(
            child: detailed
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Same Wi-Fi required',
                        style: TextStyle(
                          fontFamily: PerchFonts.display,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: PerchColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$message $_detail',
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: PerchColors.textMuted,
                        ),
                      ),
                    ],
                  )
                : const Text(
                    message,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.35,
                      color: PerchColors.textBody,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
