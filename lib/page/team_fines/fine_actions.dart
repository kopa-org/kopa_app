import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/utils/app_analytics.dart';

/// Asks, then marks [entries] as paid: one fine, or all of one player's.
Future<void> confirmMarkPaid(
  BuildContext context,
  FineBoxCubit cubit,
  List<FineEntry> entries,
) async {
  if (entries.isEmpty) return;
  final l10n = AppLocalizations.of(context)!;
  final messenger = AppMessenger.of(context);
  final amount = l10n.amountKroner(
    entries.fold(0, (sum, entry) => sum + entry.fine.owedAmount),
  );
  final confirmed = await _confirm(
    context,
    title: l10n.fineBoxMarkPaid,
    body: entries.length == 1
        ? l10n.fineBoxMarkPaidBody(
            entries.single.fine.fineTypeDetails.title,
            entries.single.user.name,
          )
        : l10n.fineBoxMarkAllPaidBody(entries.first.user.name, amount),
    action: l10n.fineBoxMarkPaid,
  );
  if (!confirmed || cubit.isClosed) return;

  if (await cubit.markPaid([for (final entry in entries) entry.fine.id])) {
    AppAnalytics.logEvent(
      'fine_marked_paid_by_admin',
      parameters: {'fine_count': entries.length},
    );
  } else {
    messenger.show(l10n.fineBoxMarkPaidFailed, tone: AppMessageTone.error);
  }
}

/// Asks, then deletes a fine nobody has paid yet.
Future<void> confirmDeleteFine(
  BuildContext context,
  FineBoxCubit cubit,
  FineEntry entry,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = AppMessenger.of(context);
  final confirmed = await _confirm(
    context,
    title: l10n.fineBoxDeleteFine,
    body: l10n.fineBoxDeleteFineBody(
      entry.fine.fineTypeDetails.title,
      entry.user.name,
    ),
    action: l10n.fineBoxDeleteFine,
    destructive: true,
  );
  if (!confirmed || cubit.isClosed) return;

  if (await cubit.deleteFine(entry.fine.id)) {
    AppAnalytics.logEvent('fine_deleted');
  } else {
    messenger.show(l10n.fineBoxDeleteFailed, tone: AppMessageTone.error);
  }
}

Future<void> remindPlayer(
  BuildContext context,
  FineBoxCubit cubit,
  PlayerDebt debt,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = AppMessenger.of(context);
  if (await cubit.remind(debt.user.id)) {
    AppAnalytics.logEvent(
      'fine_reminder_sent',
      parameters: {'fine_count': debt.fines.length},
    );
  } else {
    messenger.show(l10n.fineRemindFailed, tone: AppMessageTone.error);
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destructive = false,
}) async {
  final confirmed = await showAdaptiveDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog.adaptive(
      title: Text(title),
      content: Text(body),
      actions: [
        AppDialogAction(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(AppLocalizations.of(dialogContext)!.fineBoxDeleteCancel),
        ),
        AppDialogAction(
          isDefaultAction: !destructive,
          isDestructiveAction: destructive,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
