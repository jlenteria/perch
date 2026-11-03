import 'package:flutter/material.dart';

import '../theme/perch_theme.dart';

/// Small tinted pill: "Connected", "Unreachable", "VIDAA", "Current".
class SignalBadge extends StatelessWidget {
  const SignalBadge({
    super.key,
    required this.label,
    required this.color,
    this.showDot = false,
    this.pulsing = false,
    this.mono = false,
  });

  final String label;
  final Color color;
  final bool showDot;

  /// Breathes the dot while something is still in progress, so it reads as
  /// "working" rather than "stuck".
  final bool pulsing;

  final bool mono;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      // A minimum rather than a fixed height, so a larger system text size
      // grows the pill instead of clipping the label.
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            StatusDot(color: color, pulsing: pulsing, size: 6),
            const SizedBox(width: 6),
          ],
          // Narrow windows shrink the pill instead of overflowing it.
          Flexible(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                label,
                key: ValueKey(label),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: mono ? PerchFonts.mono : PerchFonts.body,
                  fontSize: mono ? 10.5 : 11.5,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A glowing status dot that can pulse.
class StatusDot extends StatefulWidget {
  const StatusDot({
    super.key,
    required this.color,
    this.pulsing = false,
    this.size = 8,
  });

  final Color color;
  final bool pulsing;
  final double size;

  @override
  State<StatusDot> createState() => _StatusDotState();
}

class _StatusDotState extends State<StatusDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant StatusDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulsing != oldWidget.pulsing) _sync();
  }

  void _sync() {
    if (widget.pulsing) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.value = 1;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Opacity(
        opacity: widget.pulsing ? 0.35 + 0.65 * _pulse.value : 1,
        child: child,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.55),
              blurRadius: widget.size,
            ),
          ],
        ),
      ),
    );
  }
}

/// Uppercase section heading with an optional trailing widget.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.title, {super.key, this.trailing, this.padding});

  final String title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(4, 24, 4, 10),
      child: Row(
        children: [
          Expanded(child: Text(title.toUpperCase(), style: PerchStyle.eyebrow)),
          ?trailing,
        ],
      ),
    );
  }
}
