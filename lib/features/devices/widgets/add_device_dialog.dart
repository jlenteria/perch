import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/layout/perch_layout.dart';
import '../../../core/models/tv_brand.dart';
import '../../../core/models/tv_device.dart';
import '../../../core/models/tv_platform.dart';
import '../../../core/theme/perch_motion.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/widgets/perch_notice.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/signal_badge.dart';
import '../../../shared/network/local_network.dart';
import 'network_note.dart';

typedef DeviceDetector = Future<TvDevice?> Function(String host);

/// Lets the user add a TV by IP, either auto-detecting its platform or
/// choosing it explicitly. Resolves to the new device, or null if cancelled.
Future<TvDevice?> showAddDeviceDialog(
  BuildContext context, {
  required DeviceDetector detect,
}) {
  return showPerchDialog<TvDevice>(
    context: context,
    builder: (_) => ChangeNotifierProvider<AddDeviceViewModel>(
      create: (_) => AddDeviceViewModel(detect: detect),
      child: const _AddDeviceDialog(),
    ),
  );
}

/// The dialog's form: two fields, the platform choice and the detection result.
class AddDeviceViewModel extends ChangeNotifier {
  AddDeviceViewModel({required this._detect});

  static const _invalidHost =
      'Enter a valid IP address, like 192.168.1.20. You can find it in the '
      "TV's network settings.";

  final DeviceDetector _detect;
  final TextEditingController hostController = TextEditingController();
  final TextEditingController nameController = TextEditingController();

  /// Null means auto-detect.
  TvPlatform? _platform;

  /// Set when the user picked a known brand instead of a protocol.
  TvBrand? _brand;
  bool _isDetecting = false;
  String? _hostError;
  String? _detectionError;
  bool _disposed = false;

  TvPlatform? get platform => _platform;
  TvBrand? get brand => _brand;
  bool get isDetecting => _isDetecting;
  String? get hostError => _hostError;
  String? get detectionError => _detectionError;

  void selectPlatform(TvPlatform? value) {
    _platform = value;
    _brand = null;
    _notify();
  }

  /// Picks a brand's known protocol. Auto-detect stays available for TVs whose
  /// model is not listed.
  void selectBrand(TvBrand value) {
    _brand = value;
    _platform = value.fallbackPlatform;
    _notify();
  }

  /// Resolves to the device to add, or null when the form cannot be submitted
  /// yet; the error getters then explain why.
  Future<TvDevice?> submit() async {
    final host = hostController.text.trim();
    if (!LocalNetwork.isValidIPv4(host)) {
      _hostError = _invalidHost;
      _notify();
      return null;
    }
    _hostError = null;
    final name = nameController.text.trim();

    final platform = _platform;
    final brand = _brand;
    if (platform != null) {
      return TvDevice(
        name: name.isEmpty
            ? brand?.defaultDeviceName ?? platform.defaultDeviceName
            : name,
        host: host,
        platform: platform,
        brand: brand,
      );
    }

    _isDetecting = true;
    _detectionError = null;
    _notify();
    TvDevice? detected;
    try {
      detected = await _detect(host);
    } on Object {
      detected = null;
    }
    _isDetecting = false;
    if (detected == null) {
      _detectionError =
          'Nothing at $host answered like a supported TV. Check the address '
          'and that the TV is on, or pick the TV type yourself.';
      _notify();
      return null;
    }
    _notify();
    return name.isEmpty ? detected : detected.copyWith(name: name);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    hostController.dispose();
    nameController.dispose();
    super.dispose();
  }
}

class _AddDeviceDialog extends StatelessWidget {
  const _AddDeviceDialog();

  Future<void> _submit(BuildContext context) async {
    final viewModel = context.read<AddDeviceViewModel>();
    final device = await viewModel.submit();
    if (device == null || !context.mounted) return;
    Navigator.pop(context, device);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AddDeviceViewModel>();
    final platform = viewModel.platform;
    final brand = viewModel.brand;
    final pad = PerchLayout.dialogPadding(context);
    return AlertDialog(
      insetPadding: PerchLayout.dialogInsets(context),
      titlePadding: EdgeInsets.fromLTRB(pad, 20, 12, 0),
      contentPadding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
      actionsPadding: EdgeInsets.fromLTRB(pad, 8, pad, 22),
      title: Row(
        children: [
          const StatusDot(color: PerchColors.primary, size: 9),
          const SizedBox(width: 12),
          const Expanded(child: Text('Add a TV')),
          IconButton(
            tooltip: 'Close',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close_rounded, color: PerchColors.textMuted),
          ),
        ],
      ),
      // Scrolls when the window is short (e.g. a resized desktop window) so the
      // form never overflows.
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const NetworkNote(),
            const SizedBox(height: 20),
            const _FieldLabel('IP address', trailing: 'IPv4'),
            TextFormField(
              controller: viewModel.hostController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: PerchStyle.mono.copyWith(
                fontSize: 16,
                color: PerchColors.text,
                letterSpacing: 0.5,
              ),
              decoration: InputDecoration(
                hintText: '192.168.1.20',
                errorText: viewModel.hostError,
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('Name', hint: '(optional)'),
            TextFormField(
              controller: viewModel.nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                hintText:
                    brand?.defaultDeviceName ??
                    platform?.defaultDeviceName ??
                    'e.g. Bedroom TV',
              ),
            ),
            const SizedBox(height: 16),
            const _FieldLabel('TV type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PlatformChip(
                  label: 'Auto-detect',
                  icon: Icons.auto_awesome_rounded,
                  selected: platform == null,
                  onTap: () => viewModel.selectPlatform(null),
                ),
                for (final option in TvBrand.values)
                  _PlatformChip(
                    label: option.label,
                    icon: Icons.tv_rounded,
                    selected: brand == option,
                    onTap: () => viewModel.selectBrand(option),
                  ),
                for (final option in TvPlatform.values)
                  _PlatformChip(
                    label: option.shortLabel,
                    selected: brand == null && platform == option,
                    onTap: () => viewModel.selectPlatform(option),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              brand != null
                  ? '${brand.label} · ${brand.fallbackPlatform.label} · '
                        '${brand.fallbackPlatform.transport}'
                  : platform == null
                  ? 'Perch probes the address and recognises the platform.'
                  : '${platform.label} · ${platform.transport}',
              style: const TextStyle(
                fontSize: 12.5,
                color: PerchColors.textMuted,
              ),
            ),
            if (viewModel.detectionError case final error?) ...[
              const SizedBox(height: 16),
              NoticeCard(
                notice: PerchNotice(
                  title: 'No TV found',
                  message: error,
                  tone: NoticeTone.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: viewModel.isDetecting ? null : () => _submit(context),
          child: viewModel.isDetecting
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: PerchColors.textBody,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text('Detecting…'),
                  ],
                )
              : const Text('Add TV'),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.hint, this.trailing});

  final String text;
  final String? hint;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 2, right: 2),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: text,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: PerchColors.textBody,
                    ),
                  ),
                  if (hint case final hint?)
                    TextSpan(
                      text: ' $hint',
                      style: const TextStyle(
                        fontSize: 13,
                        color: PerchColors.textFaint,
                      ),
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: 8),
            Text(trailing, style: PerchStyle.mono.copyWith(fontSize: 11)),
          ],
        ],
      ),
    );
  }
}

class _PlatformChip extends StatelessWidget {
  const _PlatformChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PerchColors.primarySoft : PerchColors.textBody;
    return Pressable(
      onPressed: onTap,
      semanticLabel: label,
      pressedScale: 0.96,
      height: 36,
      borderRadius: BorderRadius.circular(10),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: selected
            ? PerchColors.primary.withValues(alpha: 0.16)
            : PerchColors.card,
        border: Border.all(
          color: selected
              ? PerchColors.primary.withValues(alpha: 0.6)
              : PerchColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
