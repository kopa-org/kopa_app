import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';

enum LineupUnsavedChangesAction { save, discard }

class LineupUnsavedChangesDialog extends StatelessWidget {
  /// What was not saved; the line-up when null.
  final String? title;

  const LineupUnsavedChangesDialog({super.key, this.title});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog.adaptive(
      title: Text(title ?? l10n.lineupUnsavedChangesTitle),
      content: Text(l10n.lineupUnsavedChangesMessage),
      actions: [
        AppDialogAction(
          key: const ValueKey('lineup-unsaved-discard'),
          isDestructiveAction: true,
          onPressed: () => Navigator.of(context).pop(
            LineupUnsavedChangesAction.discard,
          ),
          child: Text(l10n.lineupUnsavedChangesDiscard),
        ),
        AppDialogAction(
          key: const ValueKey('lineup-unsaved-save'),
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(
            LineupUnsavedChangesAction.save,
          ),
          child: Text(l10n.lineupUnsavedChangesSave),
        ),
      ],
    );
  }
}
