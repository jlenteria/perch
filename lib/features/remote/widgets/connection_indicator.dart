import 'package:flutter/material.dart';

import '../../../core/errors/tv_exception.dart';
import '../../../core/layout/perch_layout.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/tv_controller.dart';
import '../../../core/widgets/signal_badge.dart';

/// The words for [status], owned here so the list, the remote header, the
/// footer and the banner cannot disagree.
///
/// [retrying] renames the in-flight state: opening a link that just dropped, or
/// re-attempting one that failed, is not the first handshake of a session.
String statusLabel(ConnectionStatus status, {bool retrying = false}) =>
    switch (status) {
      ConnectionStatus.connected => 'Connected',
      ConnectionStatus.connecting => retrying ? 'Reconnecting' : 'Connecting',
      ConnectionStatus.pairing => 'Waiting for TV',
      ConnectionStatus.failed => 'Connection failed',
      ConnectionStatus.disconnected => 'Not connected',
    };

/// How each connection state is worded and coloured, so the list, the remote
/// header and the footer never disagree.
extension ConnectionStatusLook on ConnectionStatus {
  String get label => statusLabel(this);

  Color get color => switch (this) {
    ConnectionStatus.connected => PerchColors.online,
    ConnectionStatus.connecting => PerchColors.warning,
    ConnectionStatus.pairing => PerchColors.signal,
    ConnectionStatus.failed => PerchColors.danger,
    ConnectionStatus.disconnected => PerchColors.textMuted,
  };

  bool get isWorking =>
      this == ConnectionStatus.connecting || this == ConnectionStatus.pairing;
}

/// A short name for why the last attempt failed, e.g. for the remote's footer.
String failureLabel(TvException? error) => switch (error) {
  TvUnreachableException() => 'No response',
  NoLocalNetworkException() => 'No Wi-Fi',
  TvPairingException() => 'Pairing failed',
  TvProtocolException() => 'Unexpected reply',
  TvUnsupportedException() => 'Unsupported',
  null => 'Failed',
};

/// Pill-shaped connection status, shown next to a TV's name.
class ConnectionStatusChip extends StatelessWidget {
  const ConnectionStatusChip({super.key, required this.status, this.label});

  final ConnectionStatus status;

  /// Overrides the wording for [status], so a remote that is mid-retry can say
  /// "Reconnecting" while a device list — which never reconnects on its own —
  /// keeps saying "Connecting".
  final String? label;

  @override
  Widget build(BuildContext context) {
    return SignalBadge(
      label: label ?? status.label,
      color: status.color,
      showDot: true,
      pulsing: status.isWorking,
    );
  }
}

/// Explains pairing and connection failures above the remote.
class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner({
    super.key,
    required this.status,
    required this.error,
    required this.isRetrying,
    required this.onRetry,
  });

  final ConnectionStatus status;
  final TvException? error;

  /// Whether [status] is a re-attempt, so the failure banner can stay on screen
  /// and say it is retrying instead of collapsing.
  final bool isRetrying;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // A retry keeps the failure banner in place rather than swapping in a new
    // one: this slot sits above a keypad that is taller than the leftover
    // screen, so growing or collapsing it slides the keys out from under the
    // very tap that started the attempt. The failure it is retrying stays on
    // screen, reworded.
    final showsFailure = switch ((status, isRetrying)) {
      (ConnectionStatus.failed, _) => true,
      (ConnectionStatus.connecting, true) => error != null,
      _ => false,
    };
    final isRetryBanner = status == ConnectionStatus.connecting;

    // Banners arrive and leave instead of replacing each other mid-frame.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: switch ((status, showsFailure)) {
        (ConnectionStatus.pairing, _) => const _Banner(
          key: ValueKey('pairing'),
          tint: PerchColors.signal,
          icon: Icons.tv_rounded,
          title: 'Check your TV',
          message: 'Follow the pairing prompt on the screen to continue.',
        ),
        (_, true) => _Banner(
          key: const ValueKey('failed'),
          tint: PerchColors.danger,
          icon: isRetryBanner
              ? Icons.sync_rounded
              : Icons.warning_amber_rounded,
          title: isRetryBanner
              ? statusLabel(status, retrying: true)
              : (error?.title ?? "Couldn't connect"),
          // The failure it is retrying is still the most useful sentence on
          // the screen, so it keeps it. A retry banner is only ever built with
          // an error to show, which is why there is no retry-specific fallback.
          message:
              error?.message ??
              "Couldn't connect to the TV. Check that it's on, then retry.",
          action: TextButton(
            onPressed: isRetryBanner ? null : onRetry,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              backgroundColor: PerchColors.danger.withValues(alpha: 0.22),
              disabledBackgroundColor: PerchColors.danger.withValues(
                alpha: 0.10,
              ),
              foregroundColor: PerchColors.dangerSoft,
              disabledForegroundColor: PerchColors.textMuted,
              textStyle: const TextStyle(
                fontFamily: PerchFonts.body,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(isRetryBanner ? 'Retrying…' : 'Retry'),
          ),
        ),
        _ => const SizedBox(key: ValueKey('quiet'), width: double.infinity),
      },
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    super.key,
    required this.tint,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final Color tint;
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    // The retry button is the last thing that should squeeze the explanation:
    // on a narrow window it moves below the words instead.
    final compact = PerchLayout.isCompact(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tint.withValues(alpha: 0.28)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tint.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 17, color: tint),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: PerchFonts.display,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: PerchColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        message,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: PerchColors.textBody,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact && action != null) ...[
                  const SizedBox(width: 8),
                  action,
                ],
              ],
            ),
            if (compact && action != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(alignment: Alignment.centerRight, child: action),
              ),
          ],
        ),
      ),
    );
  }
}
