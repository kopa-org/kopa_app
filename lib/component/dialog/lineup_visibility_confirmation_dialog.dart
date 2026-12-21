import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';

class LineupVisibilityConfirmationDialog extends StatelessWidget {
  const LineupVisibilityConfirmationDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog.adaptive(
      content: Text(l10n.lineupVisibilityRevealMessage),
      actions: [
        AppDialogAction(
          key: const ValueKey('lineup-visibility-reveal-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.lineupVisibilityRevealCancel),
        ),
        AppDialogAction(
          key: const ValueKey('lineup-visibility-reveal-confirm'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.lineupVisibilityRevealConfirm),
        ),
      ],
    );
  }
}
