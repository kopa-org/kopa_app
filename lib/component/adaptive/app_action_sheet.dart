import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/platform.dart';

/// One choice in [showAppActionSheet].
class AppSheetAction<T> {
  final T value;
  final String label;
  final IconData? icon;
  final bool isDestructive;

  /// Marks the current choice (bold on iOS, a check mark on Android).
  final bool isSelected;
  final bool enabled;
  final Key? key;

  const AppSheetAction({
    required this.value,
    required this.label,
    this.icon,
    this.isDestructive = false,
    this.isSelected = false,
    this.enabled = true,
    this.key,
  });
}

/// Shows a short list of actions and returns the picked value, or null when
/// dismissed. iOS gets an action sheet with a cancel button; Android gets a
/// Material bottom sheet that closes on back or a tap outside.
Future<T?> showAppActionSheet<T>({
  required BuildContext context,
  String? title,
  String? message,
  required List<AppSheetAction<T>> actions,
  required String cancelLabel,
}) {
  if (usesCupertinoControls(context)) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (sheetContext) => CupertinoActionSheet(
        title: title == null ? null : Text(title),
        message: message == null ? null : Text(message),
        actions: [
          for (final action in actions)
            CupertinoActionSheetAction(
              key: action.key,
              isDestructiveAction: action.isDestructive,
              isDefaultAction: action.isSelected,
              onPressed: action.enabled
                  ? () => Navigator.of(sheetContext).pop(action.value)
                  : () {},
              child: Opacity(
                opacity: action.enabled ? 1 : .4,
                child: Text(action.label),
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(sheetContext).pop(),
          child: Text(cancelLabel),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final error = theme.colorScheme.error;

      return SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .7,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 8),
            children: [
              if (title != null || message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(title, style: theme.textTheme.titleLarge),
                      if (message != null)
                        Text(
                          message,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              for (final action in actions)
                ListTile(
                  key: action.key,
                  enabled: action.enabled,
                  trailing: action.isSelected ? const Icon(Icons.check) : null,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: action.icon == null ? null : Icon(action.icon),
                  iconColor: action.isDestructive ? error : null,
                  textColor: action.isDestructive ? error : null,
                  title: Text(action.label),
                  onTap: () => Navigator.of(sheetContext).pop(action.value),
                ),
            ],
          ),
        ),
      );
    },
  );
}
