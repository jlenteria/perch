import 'package:flutter/material.dart';

import '../../../core/layout/perch_layout.dart';
import '../../../core/models/tv_device.dart';
import '../../../core/models/tv_platform.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/tv_controller.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/signal_badge.dart';
import '../../remote/widgets/connection_indicator.dart';

/// A TV in the list: saved, or just found by a scan ([isNew]).
class DeviceTile extends StatelessWidget {
  const DeviceTile({
    super.key,
    required this.device,
    required this.onTap,
    this.onLongPress,
    this.onMore,
    this.status,
    this.isNew = false,
  });

  final TvDevice device;

  /// Null disables the card, e.g. while a scan is running.
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Opens the TV's actions (rename, remove). Hidden when null.
  final VoidCallback? onMore;

  /// Where the last remote session left the TV; null if not opened yet.
  final ConnectionStatus? status;

  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final accent = isNew ? PerchColors.signal : status?.color;
    // On a narrow card there is no room for the name and the status side by
    // side; the status moves below, where it still reads.
    final compact = PerchLayout.isCompact(context);
    return GestureDetector(
      onLongPress: onTap == null ? null : onLongPress,
      child: Pressable(
        onPressed: onTap,
        semanticLabel: device.name,
        pressedScale: 0.985,
        decoration: PerchStyle.card(
          color: isNew ? PerchColors.surface : PerchColors.card,
          border: isNew
              ? PerchColors.signal.withValues(alpha: 0.25)
              : PerchColors.border,
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          children: [
            _DeviceIcon(platform: device.platform, accent: accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          device.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(fontSize: 16.5),
                        ),
                      ),
                      if (isNew) ...[
                        const SizedBox(width: 8),
                        const SignalBadge(
                          label: 'New',
                          color: PerchColors.signal,
                        ),
                      ] else if (status != null && !compact) ...[
                        const SizedBox(width: 8),
                        Flexible(child: ConnectionStatusChip(status: status)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${device.platformLabel} · ${device.host}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PerchStyle.mono,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    isNew ? 'Found on this network · tap to add' : _pairing,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: PerchColors.textMuted,
                    ),
                  ),
                  if (!isNew && status != null && compact) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ConnectionStatusChip(status: status),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            if (onMore case final onMore?)
              IconButton(
                tooltip: 'More',
                onPressed: onMore,
                style: IconButton.styleFrom(
                  backgroundColor: PerchColors.surface,
                  side: const BorderSide(color: PerchColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.more_horiz_rounded,
                  color: PerchColors.textBody,
                ),
              )
            else
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: PerchColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: PerchColors.border),
                ),
                child: Icon(
                  isNew ? Icons.add_rounded : Icons.chevron_right_rounded,
                  size: 20,
                  color: isNew ? PerchColors.signal : PerchColors.textBody,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// What the TV needs before it takes commands, from what is stored.
  String get _pairing => switch (device.platform) {
    TvPlatform.vidaa ||
    TvPlatform.roku ||
    TvPlatform.eshare => 'No pairing needed',
    _ when device.credential != null => 'Paired with this device',
    TvPlatform.androidTv => 'Pairs with a code on first connect',
    _ => 'Asks for approval on first connect',
  };
}

class _DeviceIcon extends StatelessWidget {
  const _DeviceIcon({required this.platform, this.accent});

  final TvPlatform platform;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent;
    return SizedBox.square(
      dimension: 54,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF233056), Color(0xFF1A2236)],
              ),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: PerchColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(
              _iconFor(platform),
              size: 25,
              color: PerchColors.primarySoft,
            ),
          ),
          if (accent != null)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  color: PerchColors.card,
                  shape: BoxShape.circle,
                ),
                child: StatusDot(color: accent, size: 10),
              ),
            ),
        ],
      ),
    );
  }

  static IconData _iconFor(TvPlatform platform) => switch (platform) {
    TvPlatform.androidTv => Icons.smart_display_outlined,
    TvPlatform.roku => Icons.connected_tv_rounded,
    _ => Icons.tv_rounded,
  };
}
