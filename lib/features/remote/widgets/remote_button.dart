import 'package:flutter/material.dart';

import '../../../core/theme/perch_theme.dart';
import '../../../core/widgets/pressable.dart';

enum RemoteButtonStyle {
  /// Slate key with a hairline rim, the default for every remote button.
  standard,

  /// No surface of its own, for keys sitting inside a pod (D-pad, rockers).
  flat,

  /// Red key reserved for power.
  power,

  /// Blue key for the D-pad's OK.
  accent,
}

/// A remote control key. With [repeatOnHold], holding the key re-fires
/// [onPressed] (for volume, channel and navigation).
class RemoteButton extends StatelessWidget {
  const RemoteButton({
    super.key,
    this.icon,
    this.label,
    required this.onPressed,
    this.tooltip,
    this.size = 56,
    this.width,
    this.height,
    this.style = RemoteButtonStyle.standard,
    this.circle = false,
    this.repeatOnHold = false,
    this.dimmed = false,
    this.iconColor,
  }) : assert(icon != null || label != null, 'Provide an icon or a label');

  final IconData? icon;
  final String? label;
  final VoidCallback onPressed;
  final String? tooltip;
  final double size;
  final double? width;
  final double? height;
  final RemoteButtonStyle style;
  final bool circle;
  final bool repeatOnHold;

  /// Shown faded when the TV's platform lacks this key. It stays tappable so
  /// the tap can explain why nothing happened.
  final bool dimmed;

  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final w = width ?? size;
    final h = height ?? size;
    final foreground =
        iconColor ??
        switch (style) {
          RemoteButtonStyle.power || RemoteButtonStyle.accent => Colors.white,
          _ => PerchColors.textBody,
        };

    final content = icon != null
        ? Icon(icon, color: foreground, size: (h * 0.42).clamp(16, 26))
        : Text(
            label!,
            style: TextStyle(
              fontFamily: PerchFonts.display,
              fontSize: (h * 0.3).clamp(14, 22),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: foreground,
            ),
          );

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.4 : 1,
      child: Pressable(
        onPressed: onPressed,
        tooltip: tooltip,
        width: w,
        height: h,
        repeatOnHold: repeatOnHold,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: BorderRadius.circular(
          style == RemoteButtonStyle.flat ? 16 : PerchStyle.radiusCard,
        ),
        pressedScale: style == RemoteButtonStyle.flat ? 0.88 : 0.94,
        decoration: _decoration,
        child: content,
      ),
    );
  }

  BoxDecoration? get _decoration => switch (style) {
    RemoteButtonStyle.flat => null,
    RemoteButtonStyle.standard => const BoxDecoration(
      color: PerchColors.card,
      border: Border.fromBorderSide(BorderSide(color: PerchColors.border)),
      boxShadow: PerchStyle.tactileShadow,
    ),
    RemoteButtonStyle.power => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [PerchColors.power, PerchColors.powerDeep],
      ),
      border: Border.all(color: const Color(0x4DF87171)),
      boxShadow: [
        BoxShadow(
          color: PerchColors.danger.withValues(alpha: 0.28),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    RemoteButtonStyle.accent => BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [PerchColors.primaryBright, PerchColors.primaryDeep],
      ),
      border: Border.all(color: const Color(0x667A9BFF)),
      boxShadow: [
        BoxShadow(
          color: PerchColors.primaryDeep.withValues(alpha: 0.5),
          blurRadius: 22,
          offset: const Offset(0, 4),
        ),
      ],
    ),
  };
}

/// A key with a small caption beneath, like POWER and INPUT on a hardware
/// remote.
class CaptionedRemoteButton extends StatelessWidget {
  const CaptionedRemoteButton({
    super.key,
    required this.caption,
    required this.button,
  });

  final String caption;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: 8),
        Text(
          caption.toUpperCase(),
          style: PerchStyle.eyebrow.copyWith(fontSize: 10, letterSpacing: 1.2),
        ),
      ],
    );
  }
}

/// Wide key with an icon and a word: Back, Home, Menu, and the app shortcuts.
class LabelledRemoteButton extends StatelessWidget {
  const LabelledRemoteButton({
    super.key,
    required this.label,
    required this.leading,
    required this.onPressed,
    this.height = 48,
    this.dimmed = false,
    this.vertical,
  });

  final String label;
  final Widget leading;
  final VoidCallback onPressed;
  final double height;
  final bool dimmed;

  /// Puts [leading] above the label instead of beside it. Null decides from
  /// the width the button is given: a word and an icon side by side need about
  /// 110 px, and below that the word would be cut to nothing.
  final bool? vertical;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            vertical ??
            (constraints.hasBoundedWidth && constraints.maxWidth < 110);
        return AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: dimmed ? 0.4 : 1,
          child: Pressable(
            onPressed: onPressed,
            semanticLabel: label,
            height: height,
            borderRadius: BorderRadius.circular(PerchStyle.radiusCard),
            decoration: const BoxDecoration(
              color: PerchColors.card,
              border: Border.fromBorderSide(
                BorderSide(color: PerchColors.border),
              ),
              boxShadow: PerchStyle.tactileShadow,
            ),
            padding: EdgeInsets.symmetric(horizontal: stack ? 4 : 10),
            child: stack
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      leading,
                      const SizedBox(height: 3),
                      Flexible(
                        // Keeps the word whole when the system text size is
                        // turned up, instead of clipping it.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                              color: PerchColors.text,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      leading,
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                            color: PerchColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}
