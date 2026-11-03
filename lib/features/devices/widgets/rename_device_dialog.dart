import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/layout/perch_layout.dart';
import '../../../core/theme/perch_motion.dart';

/// Resolves to the new name, or null if cancelled.
Future<String?> showRenameDeviceDialog(
  BuildContext context, {
  required String currentName,
}) {
  return showPerchDialog<String>(
    context: context,
    builder: (_) => ChangeNotifierProvider<RenameDeviceViewModel>(
      create: (_) => RenameDeviceViewModel(currentName: currentName),
      child: const _RenameDeviceDialog(),
    ),
  );
}

/// Owns the text field, so the dialog itself has no state.
class RenameDeviceViewModel extends ChangeNotifier {
  RenameDeviceViewModel({required String currentName})
    : controller = TextEditingController(text: currentName);

  final TextEditingController controller;

  String get name => controller.text;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
}

class _RenameDeviceDialog extends StatelessWidget {
  const _RenameDeviceDialog();

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RenameDeviceViewModel>();
    final pad = PerchLayout.dialogPadding(context);
    return AlertDialog(
      insetPadding: PerchLayout.dialogInsets(context),
      titlePadding: EdgeInsets.fromLTRB(pad, 20, pad, 0),
      contentPadding: EdgeInsets.fromLTRB(pad, 18, pad, 8),
      actionsPadding: EdgeInsets.fromLTRB(pad, 8, pad, 20),
      title: const Text('Rename TV'),
      content: TextField(
        controller: viewModel.controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (_) => Navigator.pop(context, viewModel.name),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, viewModel.name),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
