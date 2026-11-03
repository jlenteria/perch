import 'dart:async';

import 'package:flutter/material.dart';

import '../settings/perch_settings_scope.dart';
import '../theme/perch_theme.dart';

/// A tactile surface: dips slightly while held and springs back on release,
/// so a tap feels like pressing a physical key.
///
/// With [repeatOnHold], holding re-fires [onPressed] (volume, channel and
/// navigation keys), the way a hardware remote repeats a held button.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onPressed,
    required this.child,
    this.decoration,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(PerchStyle.radiusCard),
    ),
    this.shape = BoxShape.rectangle,
    this.width,
    this.height,
    this.padding,
    this.tooltip,
    this.semanticLabel,
    this.repeatOnHold = false,
    this.pressedScale = 0.95,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final BoxDecoration? decoration;
  final BorderRadius borderRadius;
  final BoxShape shape;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final String? tooltip;
  final String? semanticLabel;
  final bool repeatOnHold;
  final double pressedScale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  static const _defaultRepeatInterval = Duration(milliseconds: 180);

  Timer? _repeatTimer;
  bool _isPressed = false;

  void _startRepeating() {
    _repeatTimer?.cancel();
    final interval =
        PerchSettingsScope.read(context)?.value.repeatSpeed.interval ??
        _defaultRepeatInterval;
    _repeatTimer = Timer.periodic(interval, (_) => widget.onPressed?.call());
  }

  void _stopRepeating() {
    _repeatTimer?.cancel();
    _repeatTimer = null;
  }

  @override
  void dispose() {
    _stopRepeating();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCircle = widget.shape == BoxShape.circle;
    final ShapeBorder inkShape = isCircle
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: widget.borderRadius);
    final enabled = widget.onPressed != null;

    Widget surface = AnimatedScale(
      duration: const Duration(milliseconds: 140),
      // Overshoots slightly on release so a press feels physical.
      curve: Curves.easeOutBack,
      scale: _isPressed ? widget.pressedScale : 1,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 160),
        opacity: enabled ? 1 : 0.45,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: widget.decoration?.copyWith(
            shape: widget.shape,
            borderRadius: isCircle ? null : widget.borderRadius,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: inkShape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onPressed,
              customBorder: inkShape,
              splashColor: Colors.white.withValues(alpha: 0.06),
              highlightColor: Colors.white.withValues(alpha: 0.05),
              onHighlightChanged: (value) => setState(() => _isPressed = value),
              child: Padding(
                padding: widget.padding ?? EdgeInsets.zero,
                // Hugs the content unless a size was given, so chips stay
                // chip-sized; parents with tight constraints still fill.
                child: Center(
                  widthFactor: widget.width == null ? 1 : null,
                  heightFactor: widget.height == null ? 1 : null,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.repeatOnHold && enabled) {
      surface = GestureDetector(
        onLongPressStart: (_) => _startRepeating(),
        onLongPressEnd: (_) => _stopRepeating(),
        onLongPressCancel: _stopRepeating,
        child: surface,
      );
    }

    if (widget.semanticLabel case final label?) {
      surface = Semantics(button: true, label: label, child: surface);
    }

    final tooltip = widget.tooltip;
    return tooltip == null
        ? surface
        : Tooltip(message: tooltip, child: surface);
  }
}

/// Round, quiet button for headers: back, reconnect, overflow.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 40,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      tooltip: tooltip,
      onPressed: onPressed,
      shape: BoxShape.circle,
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: PerchColors.card,
        border: Border.fromBorderSide(BorderSide(color: PerchColors.border)),
      ),
      child: Icon(icon, size: 19, color: PerchColors.textBody),
    );
  }
}
