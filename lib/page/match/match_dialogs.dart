import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';

/// Asks before something is deleted for good.
Future<bool> confirmMatchDeletion(BuildContext context, String title) async {
  final l10n = AppLocalizations.of(context)!;
  return await showAdaptiveDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog.adaptive(
          title: Text(title),
          content: Text(l10n.matchDeleteConfirmation),
          actions: [
            AppDialogAction(
              child: Text(l10n.commonCancel),
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            AppDialogAction(
              isDestructiveAction: true,
              child: Text(l10n.commonDelete),
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ) ??
      false;
}

Future<void> showMatchDeletionError(
  BuildContext context,
  String message,
) =>
    showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        content: Text(message),
        actions: [
          AppDialogAction(
            child: Text(AppLocalizations.of(dialogContext)!.commonOk),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
