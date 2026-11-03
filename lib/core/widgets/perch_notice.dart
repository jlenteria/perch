import 'package:flutter/material.dart';

import '../errors/tv_exception.dart';
import '../theme/perch_theme.dart';

enum NoticeTone {
  error(PerchColors.danger, Icons.error_outline_rounded),
  warning(PerchColors.warning, Icons.warning_amber_rounded),
  info(PerchColors.primarySoft, Icons.info_outline_rounded),
  success(PerchColors.online, Icons.check_circle_outline_rounded);

  const NoticeTone(this.color, this.icon);

  final Color color;
  final IconData icon;
}

/// Something worth telling the user: a headline, an optional explanation and
/// how serious it is.
@immutable
class PerchNotice {
  const PerchNotice({
    required this.title,
    this.message,
    this.tone = NoticeTone.info,
    this.actionLabel,
    this.onAction,
  });

  factory PerchNotice.error(TvException error) => PerchNotice(
    title: error.title,
    message: error.message,
    tone: error is TvUnsupportedException
        ? NoticeTone.warning
        : NoticeTone.error,
  );

  final String title;
  final String? message;
  final NoticeTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// Shows [notice] as a floating card at the bottom of the screen, replacing
/// any that is already showing.
void showNotice(BuildContext context, PerchNotice notice) {
  if (!context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(),
        // The card draws its own shadow; clipping would cut it off square.
        clipBehavior: Clip.none,
        duration: notice.tone == NoticeTone.error
            ? const Duration(seconds: 6)
            : const Duration(seconds: 4),
        content: NoticeCard(
          notice: notice,
          floating: true,
          onClose: messenger.hideCurrentSnackBar,
        ),
      ),
    );
}

/// The notice itself, also used inline inside dialogs.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    this.floating = false,
    this.onClose,
  });

  final PerchNotice notice;

  /// Floating cards sit on an opaque surface with a shadow; inline ones are
  /// a tinted panel within their parent.
  final bool floating;

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final color = notice.tone.color;
    final message = notice.message;
    final action = notice.onAction;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
        decoration: BoxDecoration(
          color: floating
              ? Color.alphaBlend(
                  color.withValues(alpha: 0.10),
                  PerchColors.cardHigh,
                )
              : color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.32)),
          boxShadow: floating
              ? const [
                  BoxShadow(
                    color: Color(0xA6000000),
                    blurRadius: 32,
                    offset: Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(notice.tone.icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notice.title,
                      style: const TextStyle(
                        fontFamily: PerchFonts.display,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: PerchColors.text,
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        message,
                        style: const TextStyle(
                          fontFamily: PerchFonts.body,
                          fontSize: 13,
                          height: 1.4,
                          color: PerchColors.textBody,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (action != null && notice.actionLabel != null) ...[
              const SizedBox(width: 6),
              TextButton(
                onPressed: () {
                  onClose?.call();
                  action();
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  foregroundColor: PerchColors.primarySoft,
                  textStyle: const TextStyle(
                    fontFamily: PerchFonts.body,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: Text(notice.actionLabel!),
              ),
            ],
            if (onClose case final onClose?)
              IconButton(
                tooltip: 'Dismiss',
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: PerchColors.textMuted,
                ),
              )
            else
              const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
