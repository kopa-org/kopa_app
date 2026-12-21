import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/platform.dart';
import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';

/// Asks for a task name and pops with the trimmed text, or null on cancel.
///
/// The dialog owns its text controller so it is only disposed once the exit
/// animation has finished and the field is gone from the tree.
class TaskNameDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final String? hint;
  final String initialName;

  const TaskNameDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    this.hint,
    this.initialName = '',
  });

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    String? hint,
    String initialName = '',
  }) async {
    final name = await showAdaptiveDialog<String>(
      context: context,
      builder: (_) => TaskNameDialog(
        title: title,
        confirmLabel: confirmLabel,
        hint: hint,
        initialName: initialName,
      ),
    );
    return (name == null || name.isEmpty) ? null : name;
  }

  @override
  State<TaskNameDialog> createState() => _TaskNameDialogState();
}

class _TaskNameDialogState extends State<TaskNameDialog> {
  late final _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog.adaptive(
      title: Text(widget.title),
      content: usesCupertinoControls(context)
          ? Padding(
              padding: const EdgeInsets.only(top: 16),
              child: CupertinoTextField(
                key: const ValueKey('task-name-field'),
                controller: _controller,
                autofocus: true,
                maxLength: 80,
                placeholder: widget.hint ?? l10n.matchTasksNameLabel,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            )
          : TextField(
              key: const ValueKey('task-name-field'),
              controller: _controller,
              autofocus: true,
              maxLength: 80,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.matchTasksNameLabel,
                hintText: widget.hint,
                counterText: '',
              ),
            ),
      actions: [
        AppDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.matchTasksCancel),
        ),
        AppDialogAction(
          key: const ValueKey('task-name-confirm'),
          isPrimary: true,
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
