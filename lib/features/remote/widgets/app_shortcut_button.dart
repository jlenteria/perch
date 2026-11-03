import 'package:flutter/material.dart';

import '../../../core/models/tv_app.dart';
import '../../../core/theme/perch_theme.dart';
import 'remote_button.dart';

/// One-tap launcher for a streaming app, like the branded keys on a TV's own
/// remote.
class AppShortcutButton extends StatelessWidget {
  const AppShortcutButton({
    super.key,
    required this.app,
    required this.onPressed,
    this.dimmed = false,
  });

  final TvApp app;
  final VoidCallback onPressed;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Open ${app.label}',
      child: LabelledRemoteButton(
        label: app.label,
        height: 46,
        dimmed: dimmed,
        onPressed: onPressed,
        leading: switch (app) {
          TvApp.netflix => const _NetflixMark(),
          TvApp.youtube => const _YouTubeMark(),
        },
      ),
    );
  }
}

class _NetflixMark extends StatelessWidget {
  const _NetflixMark();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'N',
      style: TextStyle(
        fontFamily: PerchFonts.display,
        fontSize: 19,
        height: 1,
        fontWeight: FontWeight.w800,
        color: PerchColors.netflix,
        shadows: [Shadow(color: Color(0x66E50914), blurRadius: 8)],
      ),
    );
  }
}

class _YouTubeMark extends StatelessWidget {
  const _YouTubeMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 17,
      decoration: BoxDecoration(
        color: PerchColors.youtube,
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Icon(
        Icons.play_arrow_rounded,
        size: 15,
        color: Colors.white,
      ),
    );
  }
}
