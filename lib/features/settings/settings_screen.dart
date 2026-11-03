import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../core/layout/perch_layout.dart';
import '../../core/models/perch_settings.dart';
import '../../core/theme/perch_motion.dart';
import '../../core/theme/perch_theme.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/perch_notice.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/signal_badge.dart';
import '../../data/settings_controller.dart';
import '../about/about_screen.dart';

/// The few choices that genuinely differ between people: feedback, repeat
/// speed, launch behaviour, and the data this device has stored.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    required this.tvCount,
    required this.onForgetAll,
  });

  final SettingsController controller;

  /// Saved TVs when the screen opens, used by the destructive action.
  final int tvCount;

  /// Removes every saved TV and its pairing. The dashboard owns the library,
  /// so it supplies the action instead of this screen reaching into storage.
  final Future<void> Function() onForgetAll;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late int _tvCount = widget.tvCount;
  bool _forgetting = false;

  Future<void> _confirmForgetAll() async {
    final confirmed = await showPerchDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        insetPadding: PerchLayout.dialogInsets(context),
        scrollable: true,
        title: const Text('Forget all TVs?'),
        content: Text(
          'Perch will remove all $_tvCount saved '
          '${_tvCount == 1 ? 'TV' : 'TVs'} and the pairing stored with '
          '${_tvCount == 1 ? 'it' : 'them'}. You can add them again at any '
          'time.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: PerchColors.danger),
            child: const Text('Forget all'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _forgetting = true);
    try {
      await widget.onForgetAll();
      if (!mounted) return;
      setState(() {
        _tvCount = 0;
        _forgetting = false;
      });
      showNotice(
        context,
        const PerchNotice(
          title: 'All TVs forgotten',
          message:
              'Nothing is left on this device. Add a TV whenever you are '
              'ready.',
          tone: NoticeTone.info,
        ),
      );
    } on Object catch (e) {
      developer.log(
        'Could not forget saved TVs',
        name: 'SettingsScreen',
        error: e,
      );
      if (!mounted) return;
      setState(() => _forgetting = false);
      showNotice(
        context,
        const PerchNotice(
          title: 'Could not forget the TVs',
          message: 'Nothing was removed. Please try again.',
          tone: NoticeTone.error,
        ),
      );
    }
  }

  Future<void> _pickRepeatSpeed() async {
    final current = widget.controller.value.repeatSpeed;
    await showPerchDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: PerchLayout.dialogInsets(context),
        scrollable: true,
        title: const Text('Key repeat speed'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final speed in KeyRepeatSpeed.values)
              ListTile(
                title: Text(speed.label),
                subtitle: Text(
                  'Repeats every ${speed.interval.inMilliseconds} ms.',
                ),
                trailing: speed == current
                    ? const Icon(
                        Icons.check_rounded,
                        color: PerchColors.primarySoft,
                      )
                    : null,
                onTap: () {
                  widget.controller.setRepeatSpeed(speed);
                  Navigator.of(dialogContext).pop();
                },
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openAbout() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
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
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final settings = widget.controller.value;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 24, 18, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: Entrance.stagger([
                    const SectionLabel(
                      'Remote',
                      padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
                    ),
                    _SettingsCard(
                      children: [
                        _ToggleRow(
                          icon: Icons.play_circle_outline_rounded,
                          title: 'Open last TV on launch',
                          subtitle:
                              'Skip the list and reconnect to the TV you used '
                              'most recently.',
                          value: settings.resumeLastTv,
                          onChanged: widget.controller.setResumeLastTv,
                        ),
                        const _RowDivider(),
                        _ActionRow(
                          icon: Icons.speed_rounded,
                          title: 'Key repeat speed',
                          subtitle:
                              'How fast volume, channel and arrow keys repeat '
                              'while held. Currently ${settings.repeatSpeed.label}.',
                          onTap: _pickRepeatSpeed,
                        ),
                      ],
                    ),
                    const SectionLabel('Data'),
                    _SettingsCard(
                      children: [
                        _ActionRow(
                          icon: Icons.delete_outline_rounded,
                          title: 'Forget all TVs',
                          subtitle: _tvCount == 0
                              ? 'No saved TVs.'
                              : 'Remove $_tvCount '
                                    '${_tvCount == 1 ? 'TV' : 'TVs'} and '
                                    '${_tvCount == 1 ? 'its' : 'their'} '
                                    'pairing from this device.',
                          danger: true,
                          onTap: _tvCount == 0 || _forgetting
                              ? null
                              : _confirmForgetAll,
                        ),
                      ],
                    ),
                    const SectionLabel('About'),
                    _SettingsCard(
                      children: [
                        _ActionRow(
                          icon: Icons.info_outline_rounded,
                          title: 'About ${AppInfo.name}',
                          subtitle: 'Version, supported TVs and credits.',
                          onTap: _openAbout,
                        ),
                      ],
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: PerchColors.card,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(PerchStyle.radiusCard),
        side: const BorderSide(color: PerchColors.border),
      ),
      child: Column(children: children),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(indent: 14, endIndent: 14, height: 1);
  }
}

class _RowIcon extends StatelessWidget {
  const _RowIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Icon(icon, size: 19, color: color),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 10, 4),
      secondary: _RowIcon(icon: icon, color: PerchColors.primarySoft),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12.5,
          height: 1.35,
          color: PerchColors.textMuted,
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? PerchColors.danger : PerchColors.primarySoft;
    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      enabled: onTap != null,
      leading: _RowIcon(icon: icon, color: color),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
          color: danger ? PerchColors.danger : PerchColors.text,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12.5,
          height: 1.35,
          color: PerchColors.textMuted,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
