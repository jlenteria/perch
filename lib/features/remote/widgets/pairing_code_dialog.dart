import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/layout/perch_layout.dart';
import '../../../core/theme/perch_motion.dart';
import '../../../core/theme/perch_theme.dart';
import '../../../core/widgets/signal_badge.dart';

/// Asks for the 6-character hexadecimal code shown on an Android TV.
/// Resolves to the code, or null if cancelled.
Future<String?> showPairingCodeDialog(
  BuildContext context, {
  required String tvName,
}) {
  return showPerchDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => ChangeNotifierProvider<PairingCodeViewModel>(
      create: (_) => PairingCodeViewModel(),
      child: _PairingCodeDialog(tvName: tvName),
    ),
  );
}

/// Owns the code field and re-opens the dialog's button as it fills up.
class PairingCodeViewModel extends ChangeNotifier {
  PairingCodeViewModel() {
    controller.addListener(notifyListeners);
  }

  static const codeLength = 6;

  final TextEditingController controller = TextEditingController();

  bool get isComplete => controller.text.length == codeLength;

  String get code => controller.text;

  @override
  void dispose() {
    controller.removeListener(notifyListeners);
    controller.dispose();
    super.dispose();
  }
}

class _PairingCodeDialog extends StatelessWidget {
  const _PairingCodeDialog({required this.tvName});

  final String tvName;

  void _submit(BuildContext context, PairingCodeViewModel viewModel) {
    if (viewModel.isComplete) Navigator.pop(context, viewModel.code);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PairingCodeViewModel>();
    final pad = PerchLayout.dialogPadding(context);
    return AlertDialog(
      insetPadding: PerchLayout.dialogInsets(context),
      title: const Row(
        children: [
          StatusDot(color: PerchColors.signal, pulsing: true),
          SizedBox(width: 12),
          Flexible(child: Text('Pair with TV')),
        ],
      ),
      scrollable: true,
      titlePadding: EdgeInsets.fromLTRB(pad, 20, pad, 0),
      contentPadding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
      actionsPadding: EdgeInsets.fromLTRB(pad, 0, pad, 20),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Enter the 6-character code shown on $tvName.'),
          const SizedBox(height: 18),
          TextField(
            controller: viewModel.controller,
            autofocus: true,
            maxLength: PairingCodeViewModel.codeLength,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(
              fontFamily: PerchFonts.mono,
              fontSize: 28,
              fontWeight: FontWeight.w500,
              letterSpacing: 10,
              color: PerchColors.text,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
              TextInputFormatter.withFunction(
                (_, value) => value.copyWith(text: value.text.toUpperCase()),
              ),
            ],
            decoration: const InputDecoration(
              counterText: '',
              hintText: 'A1B2C3',
            ),
            onSubmitted: (_) => _submit(context, viewModel),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: viewModel.isComplete
              ? () => _submit(context, viewModel)
              : null,
          child: const Text('Pair'),
        ),
      ],
    );
  }
}
