import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/perch_layout.dart';
import '../../core/models/remote_key.dart';
import '../../core/models/tv_app.dart';
import '../../core/models/tv_device.dart';
import '../../core/theme/perch_theme.dart';
import '../../core/tv_controller.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/perch_haptics.dart';
import '../../core/widgets/perch_notice.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/signal_badge.dart';
import 'remote_screen_view_model.dart';
import 'widgets/app_shortcut_button.dart';
import 'widgets/connection_indicator.dart';
import 'widgets/d_pad.dart';
import 'widgets/number_pad_sheet.dart';
import 'widgets/pairing_code_dialog.dart';
import 'widgets/power_off_dialog.dart';
import 'widgets/remote_button.dart';
import 'widgets/rocker_button.dart';
import 'widgets/source_picker.dart';

class RemoteScreen extends StatelessWidget {
  const RemoteScreen({
    super.key,
    required this.device,
    this.onDeviceChanged,
    this.onStatusChanged,
  });

  final TvDevice device;

  /// Called when the TV issues new credentials that should be persisted.
  final ValueChanged<TvDevice>? onDeviceChanged;

  /// Reports connection changes, so the device list can show them too.
  final ValueChanged<ConnectionStatus>? onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<RemoteScreenViewModel>(
      create: (context) => RemoteScreenViewModel(
        device: device,
        onDeviceChanged: onDeviceChanged,
        onStatusChanged: onStatusChanged,
        onMessage: (notice) => showNotice(context, notice),
        requestPairingCode: () async {
          if (!context.mounted) return null;
          return showPairingCodeDialog(context, tvName: device.name);
        },
      ),
      child: const _RemoteView(),
    );
  }
}

class _RemoteView extends StatelessWidget {
  const _RemoteView();

  void _send(BuildContext context, RemoteKey key) {
    PerchHaptics.tap(context);
    unawaited(context.read<RemoteScreenViewModel>().sendKey(key));
  }

  void _openApp(BuildContext context, TvApp app) {
    PerchHaptics.tap(context);
    unawaited(context.read<RemoteScreenViewModel>().openApp(app));
  }

  /// Power asks first: it drops a working connection, and the TV usually
  /// cannot be raised again over the network.
  Future<void> _confirmPower(BuildContext context) async {
    PerchHaptics.tap(context);
    final viewModel = context.read<RemoteScreenViewModel>();
    if (!await showPowerOffDialog(context, tvName: viewModel.device.name)) {
      return;
    }
    if (!context.mounted) return;
    _send(context, RemoteKey.power);
  }

  /// TVs that publish their inputs get a picker; the rest get their source key,
  /// or an explanation when they have none.
  Future<void> _openInput(BuildContext context) async {
    final viewModel = context.read<RemoteScreenViewModel>();
    if (!viewModel.supportsSources) {
      _send(context, RemoteKey.input);
      return;
    }
    PerchHaptics.tap(context);
    await showSourcePickerDialog(
      context,
      load: viewModel.fetchSources,
      select: viewModel.selectSource,
      tvName: viewModel.device.name,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RemoteScreenViewModel>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Entrance(lift: -10, child: _RemoteHeader(viewModel: viewModel)),
            Expanded(
              // The banner scrolls with the keys: on a short screen a tall
              // explanation must not squeeze the remote out of the column.
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ConnectionBanner(
                      status: viewModel.status,
                      error: viewModel.error,
                      isRetrying: viewModel.isRetrying,
                      onRetry: viewModel.connect,
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        PerchLayout.isCompact(context) ? 12 : 22,
                        20,
                        PerchLayout.isCompact(context) ? 12 : 22,
                        24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: _RemoteLayout(
                            viewModel: viewModel,
                            onKey: (key) => _send(context, key),
                            onApp: (app) => _openApp(context, app),
                            onPower: () => _confirmPower(context),
                            onInput: () => _openInput(context),
                            onShowNumberPad: () => showNumberPadSheet(
                              context,
                              onKey: (key) => _send(context, key),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // In the bottom bar slot, so notices float above the footer.
      bottomNavigationBar: Entrance(
        index: 6,
        lift: 12,
        child: _RemoteFooter(viewModel: viewModel),
      ),
    );
  }
}

class _RemoteHeader extends StatelessWidget {
  const _RemoteHeader({required this.viewModel});

  final RemoteScreenViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final device = viewModel.device;
    final status = viewModel.status;
    final statusText = statusLabel(status, retrying: viewModel.isRetrying);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: PerchColors.hairline)),
      ),
      child: Row(
        children: [
          CircleIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Back to TVs',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          device.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Tooltip(
                        message: statusText,
                        child: StatusDot(
                          color: status.color,
                          pulsing: status.isWorking,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${device.platform.shortLabel} · ${device.host}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PerchStyle.mono.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
          CircleIconButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Reconnect',
            // disconnect() does not cancel an attempt that is already running,
            // so a tap mid-handshake would close the socket underneath it and
            // then hand back that same doomed connection.
            onPressed: viewModel.isConnecting ? null : viewModel.reconnect,
          ),
        ],
      ),
    );
  }
}

class _RemoteFooter extends StatelessWidget {
  const _RemoteFooter({required this.viewModel});

  final RemoteScreenViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final device = viewModel.device;
    final status = viewModel.status;
    final statusText = statusLabel(status, retrying: viewModel.isRetrying);
    // The status is the part of the footer that matters; the platform and its
    // transport step aside before it has to be cut.
    final compact = PerchLayout.isCompact(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        color: PerchColors.panel,
        border: Border(top: BorderSide(color: PerchColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (!compact) ...[
              const Icon(
                Icons.tv_rounded,
                size: 16,
                color: PerchColors.textFaint,
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                device.platform.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: PerchColors.textBody,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (!compact) ...[
              Text(
                device.platform.transport,
                style: PerchStyle.mono.copyWith(fontSize: 10.5),
              ),
              const SizedBox(width: 10),
            ] else
              const SizedBox(width: 2),
            if (status == ConnectionStatus.failed)
              SignalBadge(
                label: failureLabel(viewModel.error),
                color: PerchColors.danger,
              )
            else
              ConnectionStatusChip(status: status, label: statusText),
          ],
        ),
      ),
    );
  }
}

class _RemoteLayout extends StatelessWidget {
  const _RemoteLayout({
    required this.viewModel,
    required this.onKey,
    required this.onApp,
    required this.onPower,
    required this.onInput,
    required this.onShowNumberPad,
  });

  final RemoteScreenViewModel viewModel;
  final ValueChanged<RemoteKey> onKey;
  final ValueChanged<TvApp> onApp;
  final VoidCallback onPower;
  final VoidCallback onInput;
  final VoidCallback onShowNumberPad;

  bool _lacks(RemoteKey key) => !viewModel.supportsKey(key);

  @override
  Widget build(BuildContext context) {
    final status = viewModel.status;
    final statusText = statusLabel(status, retrying: viewModel.isRetrying);
    // A short window keeps the same control order but tightens the spacing, and
    // the D-pad shrinks to the width it is given rather than being clipped.
    final compact = PerchLayout.isCompact(context);
    final sectionGap = SizedBox(height: compact ? 18 : 28);
    final rowGap = SizedBox(height: compact ? 10 : 12);
    final utilitySize = compact ? 60.0 : 70.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final dPadSize = constraints.maxWidth < 248
            ? constraints.maxWidth
            : 248.0;
        return Column(
          children: [
            Entrance(
              index: 1,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CaptionedRemoteButton(
                    caption: 'Power',
                    button: RemoteButton(
                      icon: Icons.power_settings_new_rounded,
                      tooltip: 'Power',
                      style: RemoteButtonStyle.power,
                      dimmed: _lacks(RemoteKey.power),
                      onPressed: onPower,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        children: [
                          const Text('STATUS', style: PerchStyle.eyebrow),
                          const SizedBox(height: 6),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: Text(
                              statusText,
                              // Keyed on both, so a re-attempt crossfades the
                              // word and the colour that goes with it.
                              key: ValueKey((status, statusText)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: status == ConnectionStatus.connected
                                    ? PerchColors.text
                                    : status.color,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  CaptionedRemoteButton(
                    caption: 'Input',
                    button: RemoteButton(
                      icon: Icons.input_rounded,
                      tooltip: 'Input',
                      dimmed:
                          !viewModel.supportsSources && _lacks(RemoteKey.input),
                      onPressed: onInput,
                    ),
                  ),
                ],
              ),
            ),
            sectionGap,
            Entrance(
              index: 2,
              scale: 0.9,
              child: DPad(onKey: onKey, size: dPadSize),
            ),
            sectionGap,
            Entrance(
              index: 3,
              child: Row(
                children: [
                  _navKey(RemoteKey.back, Icons.arrow_back_rounded),
                  const SizedBox(width: 12),
                  _navKey(RemoteKey.home, Icons.home_rounded),
                  const SizedBox(width: 12),
                  _navKey(RemoteKey.menu, Icons.menu_rounded),
                ],
              ),
            ),
            rowGap,
            Entrance(
              index: 4,
              child: Row(
                children: [
                  for (final (i, app) in TvApp.values.indexed) ...[
                    if (i > 0) const SizedBox(width: 12),
                    Expanded(
                      child: AppShortcutButton(
                        app: app,
                        dimmed: !viewModel.supportsApp(app),
                        onPressed: () => onApp(app),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            sectionGap,
            Entrance(
              index: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RockerButton(
                    label: 'VOL',
                    width: compact ? 60 : 66,
                    height: compact ? 150 : 168,
                    upIcon: Icons.add_rounded,
                    downIcon: Icons.remove_rounded,
                    upTooltip: RemoteKey.volumeUp.label,
                    downTooltip: RemoteKey.volumeDown.label,
                    dimmed: _lacks(RemoteKey.volumeUp),
                    onUp: () => onKey(RemoteKey.volumeUp),
                    onDown: () => onKey(RemoteKey.volumeDown),
                  ),
                  Column(
                    children: [
                      _UtilityKey(
                        size: utilitySize,
                        icon: Icons.volume_off_rounded,
                        caption: 'Mute',
                        dimmed: _lacks(RemoteKey.mute),
                        onPressed: () => onKey(RemoteKey.mute),
                      ),
                      const SizedBox(height: 14),
                      _UtilityKey(
                        size: utilitySize,
                        icon: Icons.dialpad_rounded,
                        caption: '123',
                        tooltip: 'Number pad',
                        onPressed: onShowNumberPad,
                      ),
                    ],
                  ),
                  RockerButton(
                    label: 'CH',
                    width: compact ? 60 : 66,
                    height: compact ? 150 : 168,
                    upIcon: Icons.keyboard_arrow_up_rounded,
                    downIcon: Icons.keyboard_arrow_down_rounded,
                    upTooltip: RemoteKey.channelUp.label,
                    downTooltip: RemoteKey.channelDown.label,
                    dimmed: _lacks(RemoteKey.channelUp),
                    onUp: () => onKey(RemoteKey.channelUp),
                    onDown: () => onKey(RemoteKey.channelDown),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _navKey(RemoteKey key, IconData icon) => Expanded(
    child: Tooltip(
      message: key.label,
      child: LabelledRemoteButton(
        label: key.label,
        dimmed: _lacks(key),
        leading: Icon(icon, size: 17, color: PerchColors.textBody),
        onPressed: () => onKey(key),
      ),
    ),
  );
}

/// Square key with its caption inside, for Mute and the number pad.
class _UtilityKey extends StatelessWidget {
  const _UtilityKey({
    required this.icon,
    required this.caption,
    required this.onPressed,
    this.tooltip,
    this.dimmed = false,
    this.size = 70,
  });

  final IconData icon;
  final String caption;
  final String? tooltip;
  final VoidCallback onPressed;
  final bool dimmed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.4 : 1,
      child: Pressable(
        tooltip: tooltip ?? caption,
        onPressed: onPressed,
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: PerchColors.card,
          border: Border.fromBorderSide(BorderSide(color: PerchColors.border)),
          boxShadow: PerchStyle.tactileShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: PerchColors.textBody),
            const SizedBox(height: 5),
            Flexible(
              // Large system text must shrink to fit the key, not wrap out of
              // the bottom of it.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  caption.toUpperCase(),
                  maxLines: 1,
                  style: PerchStyle.eyebrow.copyWith(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
