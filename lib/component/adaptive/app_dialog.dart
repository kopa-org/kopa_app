import 'package:kopa/theme/app_colors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/platform.dart';

/// A button for an `AlertDialog.adaptive`, shown with `showAdaptiveDialog`.
///
/// iOS draws a `CupertinoDialogAction`; Android draws a Material dialog
/// button. Mark the main choice [isPrimary] and anything that deletes or
/// discards [isDestructiveAction].
class AppDialogAction extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;

  /// The action the dialog exists for (bold on iOS, filled on Android).
  final bool isPrimary;

  /// The safe default, usually cancel (bold on iOS, plain text on Android).
  final bool isDefaultAction;
  final bool isDestructiveAction;

  const AppDialogAction({
    super.key,
    required this.onPressed,
    required this.child,
    this.isPrimary = false,
    this.isDefaultAction = false,
    this.isDestructiveAction = false,
  });

  @override
  Widget build(BuildContext context) {
    if (usesCupertinoControls(context)) {
      return CupertinoDialogAction(
        onPressed: onPressed,
        isDefaultAction: isPrimary || isDefaultAction,
        isDestructiveAction: isDestructiveAction,
        child: child,
      );
    }

    final error = Theme.of(context).colorScheme.error;
    if (isPrimary) {
      return FilledButton(
        onPressed: onPressed,
        style: isDestructiveAction
            ? FilledButton.styleFrom(backgroundColor: error)
            : null,
        child: child,
      );
    }
    return TextButton(
      onPressed: onPressed,
      style: isDestructiveAction
          ? TextButton.styleFrom(foregroundColor: error)
          : null,
      child: child,
    );
  }
}

/// One row in [showAppChoiceDialog].
class AppDialogChoice<T> {
  final T value;
  final String title;
  final String? subtitle;

  const AppDialogChoice({
    required this.value,
    required this.title,
    this.subtitle,
  });
}

/// Asks the user to pick one of a few [choices] and returns its value, or
/// null when cancelled. iOS stacks the choices as alert buttons; Android
/// lists them in a Material dialog.
Future<T?> showAppChoiceDialog<T>({
  required BuildContext context,
  required String title,
  String? message,
  required List<AppDialogChoice<T>> choices,
  required String cancelLabel,
}) {
  final cupertino = usesCupertinoControls(context);

  return showAdaptiveDialog<T>(
    context: context,
    builder: (dialogContext) {
      if (cupertino) {
        return CupertinoAlertDialog(
          title: Text(title),
          content: message == null ? null : Text(message),
          actions: [
            for (final choice in choices)
              CupertinoDialogAction(
                onPressed: () => Navigator.of(dialogContext).pop(choice.value),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(choice.title, textAlign: TextAlign.center),
                    if (choice.subtitle != null)
                      Text(
                        choice.subtitle!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(cancelLabel),
            ),
          ],
        );
      }

      return AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message != null) ...[
                Text(message),
                const SizedBox(height: 12),
              ],
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: choices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final choice = choices[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(choice.title),
                      subtitle: choice.subtitle == null
                          ? null
                          : Text(choice.subtitle!),
                      onTap: () =>
                          Navigator.of(dialogContext).pop(choice.value),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(cancelLabel),
          ),
        ],
      );
    },
  );
}
