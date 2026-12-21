import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';

/// Asks whether the player finished the payment in MobilePay.
Future<bool> showMobilePayPaidDialog(BuildContext context, int amount) async {
  final l10n = AppLocalizations.of(context)!;
  final paid = await showAdaptiveDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog.adaptive(
      key: const ValueKey('mobile-pay-paid-dialog'),
      title: Text(l10n.mobilePayPaidTitle(amount)),
      content: Text(l10n.mobilePayPaidBody),
      actions: [
        AppDialogAction(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.mobilePayPaidNo),
        ),
        AppDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.mobilePayPaidYes),
        ),
      ],
    ),
  );
  return paid ?? false;
}
