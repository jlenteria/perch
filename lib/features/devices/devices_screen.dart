import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_info.dart';
import '../../core/errors/tv_exception.dart';
import '../../core/models/tv_brand.dart';
import '../../core/models/tv_device.dart';
import '../../core/models/tv_platform.dart';
import '../../core/settings/perch_settings_scope.dart';
import '../../core/theme/perch_motion.dart';
import '../../core/theme/perch_theme.dart';
import '../../core/widgets/entrance.dart';
import '../../core/widgets/perch_notice.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/signal_badge.dart';
import '../../data/device_repository.dart';
import '../../data/settings_controller.dart';
import '../../discovery/network_scanner.dart';
import '../remote/remote_screen.dart';
import '../settings/settings_screen.dart';
import 'devices_screen_view_model.dart';
import 'widgets/add_device_dialog.dart';
import 'widgets/device_tile.dart';
import 'widgets/empty_devices_view.dart';
import 'widgets/network_note.dart';
import 'widgets/rename_device_dialog.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({
    super.key,
    required this.repository,
    this.scannerFactory,
  });

  final DeviceRepository repository;

  /// Replaces the network scanner, for tests.
  final NetworkScanner Function()? scannerFactory;

  static const _nothingFound = PerchNotice(
    title: 'No TVs found',
    message:
        'Make sure the TV is switched on and on the same Wi-Fi, or add it by '
        'its IP address.',
    tone: NoticeTone.warning,
  );

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<DevicesScreenViewModel>(
      create: (providerContext) {
        final settings = PerchSettingsScope.read(context);
        final viewModel = DevicesScreenViewModel(
          repository: repository,
          scannerFactory: scannerFactory,
        );
        unawaited(_boot(context, viewModel, settings));
        return viewModel;
      },
      child: const _DevicesView(),
    );
  }

  /// Opens the last used TV when asked to, and otherwise scans an empty
  /// library on the user's behalf so the first screen is never an empty list.
  Future<void> _boot(
    BuildContext context,
    DevicesScreenViewModel viewModel,
    SettingsController? settings,
  ) async {
    await viewModel.load();
    final resume = settings?.value.resumeTarget(viewModel.savedDevices);
    if (resume != null) {
      // This runs while the provider is being created, so wait for the frame
      // before pushing a route.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          unawaited(_pushRemote(context, viewModel, resume));
        }
      });
      return;
    }
    if (viewModel.savedDevices.isEmpty) {
      final ScanOutcome outcome;
      try {
        outcome = await viewModel.scan();
      } on TvException catch (e) {
        if (context.mounted) showNotice(context, PerchNotice.error(e));
        return;
      }
      if (outcome != ScanOutcome.nothingFound) return;
      if (!context.mounted) return;
      showNotice(context, _nothingFound);
    }
  }
}

class _DevicesView extends StatelessWidget {
  const _DevicesView();

  static const _maxWidth = 560.0;

  Future<void> _scan(BuildContext context) async {
    final viewModel = context.read<DevicesScreenViewModel>();
    PerchNotice? notice;
    try {
      final outcome = await viewModel.scan();
      if (outcome == ScanOutcome.nothingFound) {
        notice = DevicesScreen._nothingFound;
      }
    } on TvException catch (e) {
      notice = PerchNotice.error(e);
    }
    if (notice == null || !context.mounted) return;
    showNotice(context, notice);
  }

  Future<void> _openRemote(BuildContext context, TvDevice device) async {
    PerchSettingsScope.read(context)?.rememberLastHost(device.host);
    await _pushRemote(context, context.read<DevicesScreenViewModel>(), device);
  }

  Future<void> _addDevice(BuildContext context) async {
    final viewModel = context.read<DevicesScreenViewModel>();
    final device = await showAddDeviceDialog(context, detect: viewModel.detect);
    if (device == null || !context.mounted) return;
    await _openRemote(context, device);
  }

  Future<void> _renameDevice(BuildContext context, TvDevice device) async {
    final viewModel = context.read<DevicesScreenViewModel>();
    final name = await showRenameDeviceDialog(
      context,
      currentName: device.name,
    );
    if (name != null) await viewModel.rename(device, name);
  }

  /// Removal can be undone from the snack bar, since it also forgets any
  /// pairing the TV granted.
  Future<void> _removeDevice(BuildContext context, TvDevice device) async {
    final viewModel = context.read<DevicesScreenViewModel>();
    await viewModel.remove(device);
    if (!context.mounted) return;
    showNotice(
      context,
      PerchNotice(
        title: 'Removed ${device.name}',
        message: 'Its pairing was forgotten too.',
        tone: NoticeTone.info,
        actionLabel: 'Undo',
        onAction: () => unawaited(viewModel.save(device)),
      ),
    );
  }

  Future<void> _showDeviceActions(BuildContext context, TvDevice device) async {
    final action = await showModalBottomSheet<_DeviceAction>(
      context: context,
      showDragHandle: true,
      sheetAnimationStyle: perchSheetAnimation,
      builder: (_) => _DeviceActionsSheet(device: device),
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _DeviceAction.open:
        await _openRemote(context, device);
      case _DeviceAction.rename:
        await _renameDevice(context, device);
      case _DeviceAction.remove:
        await _removeDevice(context, device);
    }
  }

  void _openSettings(BuildContext context, SettingsController settings) {
    final viewModel = context.read<DevicesScreenViewModel>();
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SettingsScreen(
            controller: settings,
            tvCount: viewModel.savedDevices.length,
            onForgetAll: () async {
              await viewModel.forgetAll();
              settings.forgetLastHost();
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DevicesScreenViewModel>();
    final settings = PerchSettingsScope.read(context);
    // While a scan runs only Stop scan stays live, so nothing races the scan
    // for the list it is filling in.
    final locked = viewModel.isScanning;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Entrance(
              lift: -10,
              child: _TopBar(
                version: viewModel.appVersion,
                onAdd: locked ? null : () => _addDevice(context),
                onSettings: locked || settings == null
                    ? null
                    : () => _openSettings(context, settings),
              ),
            ),
            Expanded(
              child: viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _buildList(context, viewModel),
            ),
          ],
        ),
      ),
      // In the bottom bar slot, so notices float above Stop scan instead of
      // covering it.
      bottomNavigationBar: Entrance(
        index: 3,
        lift: 24,
        child: _ScanBar(
          viewModel: viewModel,
          onScan: () => _scan(context),
          maxWidth: _maxWidth,
        ),
      ),
    );
  }

  Widget _buildList(BuildContext context, DevicesScreenViewModel viewModel) {
    final saved = viewModel.savedDevices;
    final discovered = viewModel.newDevices;
    final isScanning = viewModel.isScanning;
    final progress = viewModel.scanProgress;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            // Every section is keyed, so a TV appearing mid-scan doesn't make its
            // neighbours enter again.
            children: Entrance.stagger([
              const NetworkNote(key: ValueKey('note'), detailed: true),
              if (saved.isNotEmpty) ...[
                SectionLabel(
                  key: const ValueKey('saved-label'),
                  'My TVs',
                  trailing: _CountBadge(
                    saved.length == 1 ? '1 saved' : '${saved.length} saved',
                  ),
                ),
                for (final device in saved)
                  Padding(
                    key: ValueKey('saved-${device.id}'),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Dismissible(
                      key: ValueKey(device.id),
                      direction: isScanning
                          ? DismissDirection.none
                          : DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: BoxDecoration(
                          color: PerchColors.danger.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(
                            PerchStyle.radiusCard,
                          ),
                          border: Border.all(
                            color: PerchColors.danger.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: PerchColors.dangerSoft,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Remove',
                              style: TextStyle(
                                color: PerchColors.dangerSoft,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onDismissed: (_) => _removeDevice(context, device),
                      child: DeviceTile(
                        device: device,
                        status: viewModel.statusFor(device),
                        onTap: isScanning
                            ? null
                            : () => _openRemote(context, device),
                        onLongPress: isScanning
                            ? null
                            : () => _showDeviceActions(context, device),
                        onMore: isScanning
                            ? null
                            : () => _showDeviceActions(context, device),
                      ),
                    ),
                  ),
              ],
              if (isScanning || discovered.isNotEmpty) ...[
                SectionLabel(
                  key: const ValueKey('found-label'),
                  isScanning ? 'Searching your network' : 'Found on network',
                  trailing: isScanning && progress != null
                      ? Text(
                          '${(progress * 100).round()}%',
                          style: PerchStyle.mono.copyWith(fontSize: 11),
                        )
                      : _CountBadge(
                          discovered.length == 1
                              ? '1 new'
                              : '${discovered.length} new',
                          color: PerchColors.signal,
                        ),
                ),
                for (final device in discovered)
                  Padding(
                    key: ValueKey('new-${device.id}'),
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DeviceTile(
                      device: device,
                      isNew: true,
                      onTap: isScanning
                          ? null
                          : () => _openRemote(context, device),
                    ),
                  ),
                if (isScanning && discovered.isEmpty)
                  const _SearchingPlaceholder(key: ValueKey('searching')),
              ],
              if (saved.isEmpty && discovered.isEmpty && !isScanning)
                const Padding(
                  key: ValueKey('empty'),
                  padding: EdgeInsets.only(top: 24),
                  child: EmptyDevicesView(),
                ),
              const SectionLabel(
                key: ValueKey('supported-label'),
                'Supported TVs',
              ),
              Wrap(
                key: const ValueKey('platforms'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final platform in TvPlatform.values)
                    _PlatformTag(platform: platform),
                  for (final brand in TvBrand.values) _BrandTag(brand: brand),
                ],
              ),
            ], startIndex: 1),
          ),
        ),
      ),
    );
  }
}

/// Saves and opens [device], then refreshes the list once the remote closes.
Future<void> _pushRemote(
  BuildContext context,
  DevicesScreenViewModel viewModel,
  TvDevice device,
) async {
  final stored = await viewModel.save(device);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RemoteScreen(
        device: stored,
        onDeviceChanged: viewModel.save,
        onStatusChanged: (status) => viewModel.reportStatus(stored, status),
      ),
    ),
  );
  if (context.mounted) await viewModel.refresh();
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.version,
    required this.onAdd,
    required this.onSettings,
  });

  final String? version;

  /// Null while scanning, which disables the control.
  final VoidCallback? onAdd;
  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final version = this.version;
    // The version is a convenience, not a control: it goes before the title
    // starts to shrink.
    final width = MediaQuery.sizeOf(context).width;
    final showVersion = version != null && version != 'unknown' && width >= 380;
    // The wordmark matters more than the mark once the row gets tight.
    final showLogo = width >= 300;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _DevicesView._maxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
          child: Row(
            children: [
              if (showLogo) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    AppInfo.logoAsset,
                    width: 34,
                    height: 34,
                    semanticLabel: AppInfo.name,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              // The whole free width belongs to the wordmark and version; the
              // controls keep their fixed size at the end of the row.
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppInfo.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    if (showVersion) ...[
                      const SizedBox(width: 10),
                      SignalBadge(
                        label: 'v$version',
                        color: PerchColors.primarySoft,
                        mono: true,
                      ),
                    ],
                  ],
                ),
              ),
              // The only way in for a TV a scan misses, so it carries the
              // weight the removed list entry used to.
              Pressable(
                onPressed: onAdd,
                tooltip: 'Add a TV by IP address',
                semanticLabel: 'Add a TV by IP address',
                shape: BoxShape.circle,
                width: 42,
                height: 42,
                pressedScale: 0.94,
                decoration: BoxDecoration(
                  gradient: PerchColors.primaryGradient,
                  border: Border.all(color: const Color(0x337A9BFF)),
                  boxShadow: [
                    BoxShadow(
                      color: PerchColors.indigo.withValues(alpha: 0.35),
                      blurRadius: 18,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
              IconButton(
                tooltip: 'Settings',
                onPressed: onSettings,
                icon: const Icon(Icons.settings_outlined, size: 24),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The scan control and what the scan covers, pinned under the list.
class _ScanBar extends StatelessWidget {
  const _ScanBar({
    required this.viewModel,
    required this.onScan,
    required this.maxWidth,
  });

  final DevicesScreenViewModel viewModel;
  final VoidCallback onScan;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final isScanning = viewModel.isScanning;
    final range = viewModel.scanRange;
    final lastScan = viewModel.lastScanAt;

    final String rangeText;
    if (isScanning) {
      rangeText = range == null ? 'Scanning…' : 'Scanning $range';
    } else {
      rangeText = range ?? 'Not on a local network';
    }
    final lastScanText = lastScan == null
        ? 'Not scanned yet'
        : 'Last scan ${_ago(lastScan)}';
    // With large text or a narrow window, "Last scan …" moves under the range
    // rather than squeezing it to an ellipsis.
    final stackMeta =
        MediaQuery.sizeOf(context).width < 340 ||
        MediaQuery.textScalerOf(context).scale(12) > 15;

    return Container(
      decoration: const BoxDecoration(
        color: PerchColors.panel,
        border: Border(top: BorderSide(color: PerchColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      StatusDot(
                        color: isScanning
                            ? PerchColors.signal
                            : range == null
                            ? PerchColors.danger
                            : PerchColors.primary,
                        pulsing: isScanning,
                        size: 7,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rangeText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PerchStyle.mono.copyWith(fontSize: 11.5),
                        ),
                      ),
                      if (!stackMeta)
                        Text(
                          lastScanText,
                          style: PerchStyle.mono.copyWith(fontSize: 11.5),
                        ),
                    ],
                  ),
                  if (stackMeta)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 3, right: 1),
                        child: Text(
                          lastScanText,
                          style: PerchStyle.mono.copyWith(fontSize: 11.5),
                        ),
                      ),
                    ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    child: isScanning
                        ? Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: viewModel.scanProgress,
                                    minHeight: 4,
                                    color: PerchColors.signal,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Other actions are paused until the scan '
                                  'finishes or you stop it.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: PerchColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox(width: double.infinity),
                  ),
                  const SizedBox(height: 12),
                  _ScanButton(
                    isScanning: isScanning,
                    onPressed: isScanning ? viewModel.cancelScan : onScan,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _ago(DateTime time) {
    final elapsed = DateTime.now().difference(time);
    if (elapsed.inSeconds < 45) return 'just now';
    final minutes = elapsed.inMinutes;
    if (minutes < 60) return '${minutes < 1 ? 1 : minutes} min ago';
    if (elapsed.inHours < 24) return '${elapsed.inHours} h ago';
    return '${elapsed.inDays} d ago';
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.isScanning, required this.onPressed});

  final bool isScanning;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      semanticLabel: isScanning ? 'Stop scan' : 'Scan network',
      width: double.infinity,
      height: 54,
      pressedScale: 0.98,
      borderRadius: BorderRadius.circular(16),
      decoration: isScanning
          ? BoxDecoration(
              color: PerchColors.cardHigh,
              border: Border.all(color: PerchColors.borderStrong),
            )
          : BoxDecoration(
              gradient: PerchColors.primaryGradient,
              border: Border.all(color: const Color(0x337A9BFF)),
              boxShadow: [
                BoxShadow(
                  color: PerchColors.indigo.withValues(alpha: 0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Row(
          key: ValueKey(isScanning),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isScanning ? Icons.stop_rounded : Icons.wifi_find_rounded,
              color: Colors.white,
              size: 21,
            ),
            const SizedBox(width: 10),
            Text(
              isScanning ? 'Stop scan' : 'Scan network',
              style: const TextStyle(
                fontFamily: PerchFonts.display,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.label, {this.color = PerchColors.textMuted});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => SignalBadge(label: label, color: color);
}

class _SearchingPlaceholder extends StatelessWidget {
  const _SearchingPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: PerchStyle.card(color: PerchColors.surface),
      child: const Row(
        children: [
          SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: PerchColors.signal,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Checking each address for TV control ports. TVs appear here as '
              'soon as they answer.',
              style: TextStyle(fontSize: 13, color: PerchColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformTag extends StatelessWidget {
  const _PlatformTag({required this.platform});

  final TvPlatform platform;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: platform.label,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: PerchStyle.card(color: PerchColors.surface, radius: 10),
        child: Text(
          platform.shortLabel,
          style: PerchStyle.mono.copyWith(color: PerchColors.textBody),
        ),
      ),
    );
  }
}

class _BrandTag extends StatelessWidget {
  const _BrandTag({required this.brand});

  final TvBrand brand;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${brand.label} · ${brand.fallbackPlatform.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: PerchStyle.card(color: PerchColors.surface, radius: 10),
        child: Text(
          brand.label,
          style: PerchStyle.mono.copyWith(color: PerchColors.textBody),
        ),
      ),
    );
  }
}

enum _DeviceAction { open, rename, remove }

class _DeviceActionsSheet extends StatelessWidget {
  const _DeviceActionsSheet({required this.device});

  final TvDevice device;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // Scrolls instead of overflowing when the window is short (a phone in
      // landscape, or a small desktop window).
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    device.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${device.platformDescription}  ·  ${device.host}',
                    style: PerchStyle.mono,
                  ),
                ],
              ),
            ),
            _action(
              context,
              Icons.settings_remote_rounded,
              'Open remote',
              _DeviceAction.open,
            ),
            _action(
              context,
              Icons.edit_outlined,
              'Rename',
              _DeviceAction.rename,
            ),
            _action(
              context,
              Icons.delete_outline_rounded,
              'Remove from Perch',
              _DeviceAction.remove,
              color: PerchColors.dangerSoft,
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(
    BuildContext context,
    IconData icon,
    String label,
    _DeviceAction action, {
    Color? color,
  }) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: color ?? PerchColors.textBody),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color ?? PerchColors.text,
        ),
      ),
      onTap: () => Navigator.pop(context, action),
    );
  }
}
