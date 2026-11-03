import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/errors/tv_exception.dart';
import '../../../core/layout/perch_layout.dart';
import '../../../core/models/tv_source.dart';
import '../../../core/theme/perch_motion.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/perch_notice.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/signal_badge.dart';

typedef SourceLoader = Future<List<TvSource>> Function();
typedef SourceSelector = Future<void> Function(TvSource source);

/// Lists the inputs the TV reports and switches to the one chosen. Resolves to
/// the chosen source, or null if the dialog is dismissed.
///
/// Takes [load]/[select] rather than a controller so it can be exercised
/// without a live TV, following `showAddDeviceDialog`.
Future<TvSource?> showSourcePickerDialog(
  BuildContext context, {
  required SourceLoader load,
  required SourceSelector select,
  String? tvName,
}) {
  return showPerchDialog<TvSource>(
    context: context,
    builder: (_) => ChangeNotifierProvider<SourcePickerViewModel>(
      create: (_) =>
          SourcePickerViewModel(load: load, select: select)..refresh(),
      child: _SourcePicker(tvName: tvName),
    ),
  );
}

/// The dialog's fetch-and-switch state.
class SourcePickerViewModel extends ChangeNotifier {
  SourcePickerViewModel({required this._load, required this._select});

  final SourceLoader _load;
  final SourceSelector _select;

  /// Null while the list is being fetched.
  List<TvSource>? _sources;
  String? _error;
  String? _errorTitle;
  bool _isLoading = true;
  bool _disposed = false;

  List<TvSource>? get sources => _sources;
  String? get error => _error;

  /// Headline for [error].
  String? get errorTitle => _errorTitle;
  bool get isLoading => _isLoading;

  /// Only a failed fetch needs a retry; a failed switch is retried by tapping
  /// another input.
  bool get canRetry => _error != null && _sources == null;

  Future<void> refresh() async {
    _isLoading = true;
    _sources = null;
    _error = null;
    _errorTitle = null;
    _notify();
    try {
      _sources = await _load();
      _isLoading = false;
    } catch (e) {
      _sources = null;
      _isLoading = false;
      _fail(e, fallbackTitle: "Couldn't load inputs");
    }
    _notify();
  }

  /// Returns true when the TV accepted the change, so the dialog can close.
  /// Stays open otherwise, so another input can be tried.
  Future<bool> select(TvSource source) async {
    try {
      await _select(source);
      return true;
    } catch (e) {
      _fail(e, fallbackTitle: "Couldn't switch input");
      _notify();
      return false;
    }
  }

  void _fail(Object error, {required String fallbackTitle}) {
    if (error is TvException) {
      _errorTitle = error.title;
      _error = error.message;
    } else {
      _errorTitle = fallbackTitle;
      _error = "The TV gave an answer Perch couldn't use. Try again.";
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class _SourcePicker extends StatelessWidget {
  const _SourcePicker({this.tvName});

  final String? tvName;

  Future<void> _select(BuildContext context, TvSource source) async {
    final viewModel = context.read<SourcePickerViewModel>();
    final accepted = await viewModel.select(source);
    if (!accepted || !context.mounted) return;
    Navigator.pop(context, source);
  }

  /// The spinner, the empty message or the list — never a spinner next to an
  /// error, which would suggest the TV is still answering.
  Widget _body(BuildContext context, SourcePickerViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final sources = viewModel.sources;
    if (sources == null) return const SizedBox.shrink();
    if (sources.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Text('The TV did not report any inputs.'),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: Entrance.stagger([
        for (final source in sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _SourceTile(
              key: ValueKey('source-${source.id}'),
              source: source,
              onTap: () => unawaited(_select(context, source)),
            ),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SourcePickerViewModel>();
    final error = viewModel.error;
    final pad = PerchLayout.dialogPadding(context);
    return AlertDialog(
      // Scrolls instead of overflowing when the window is short.
      scrollable: true,
      insetPadding: PerchLayout.dialogInsets(context),
      titlePadding: EdgeInsets.fromLTRB(pad, 20, 16, 0),
      contentPadding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
      actionsPadding: EdgeInsets.fromLTRB(pad, 4, pad, 20),
      title: _Header(tvName: tvName),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error case final message?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NoticeCard(
                  notice: PerchNotice(
                    title: viewModel.errorTitle ?? 'Something went wrong',
                    message: message,
                    tone: NoticeTone.error,
                  ),
                ),
              ),
            _body(context, viewModel),
          ],
        ),
      ),
      actions: [
        if (viewModel.canRetry)
          FilledButton.icon(
            onPressed: viewModel.refresh,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({this.tvName});

  final String? tvName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: PerchColors.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: PerchColors.primary.withValues(alpha: 0.3),
            ),
          ),
          child: const Icon(
            Icons.input_rounded,
            size: 20,
            color: PerchColors.primarySoft,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select input'),
              if (tvName case final name?)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      const StatusDot(color: PerchColors.signal, size: 6),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: PerchFonts.body,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: PerchColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({super.key, required this.source, required this.onTap});

  final TvSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kind = _SourceKind.of(source.name);
    final signal = source.hasSignal;
    return Pressable(
      onPressed: onTap,
      pressedScale: 0.98,
      decoration: PerchStyle.card(),
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: PerchColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: PerchColors.border),
            ),
            child: Icon(kind.icon, size: 21, color: PerchColors.textBody),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  source.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: PerchFonts.display,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: PerchColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  kind.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: PerchColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (signal != null) ...[
            const SizedBox(width: 8),
            SignalBadge(
              label: signal ? 'Signal' : 'No signal',
              color: signal ? PerchColors.online : PerchColors.textMuted,
              showDot: signal,
            ),
          ],
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: PerchColors.textFaint),
        ],
      ),
    );
  }
}

/// Recognises the usual input names so each row gets a fitting icon. Only the
/// name the TV reported is used; nothing about the connected device is
/// guessed.
enum _SourceKind {
  hdmi(Icons.settings_input_hdmi_rounded, 'HDMI input'),
  tuner(Icons.live_tv_rounded, 'TV tuner'),
  analog(Icons.settings_input_component_rounded, 'Analog input'),
  usb(Icons.usb_rounded, 'USB media'),
  pc(Icons.desktop_windows_outlined, 'PC input'),
  other(Icons.input_rounded, 'Input');

  const _SourceKind(this.icon, this.description);

  final IconData icon;
  final String description;

  static _SourceKind of(String name) {
    final n = name.toLowerCase();
    if (n.contains('hdmi')) return hdmi;
    if (RegExp(r'\b(d?tv|atv|live|antenna|cable|tuner|air)\b').hasMatch(n)) {
      return tuner;
    }
    if (RegExp(r'\b(av|cvbs|composite|component|ypbpr|scart)\b').hasMatch(n)) {
      return analog;
    }
    if (n.contains('usb') || n.contains('media')) return usb;
    if (RegExp(r'\b(pc|vga)\b').hasMatch(n)) return pc;
    return other;
  }
}
