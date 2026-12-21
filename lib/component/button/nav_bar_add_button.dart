import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';

/// One thing the user can create from a page, e.g. a match or a training.
class AddAction {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const AddAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });
}

/// iOS has no floating button; Android keeps Material's FAB. When this is
/// true a page shows no FAB. Its create actions go in the tab bar's "+"
/// when the page sits under the tab bar (see `usesTabBarAddButton`), and
/// in a [NavBarAddButton] in its header otherwise.
bool usesNavBarAddButton(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// Lets the user pick one of several create actions from an iOS action
/// sheet, then runs it.
Future<void> showAddActionSheet(
  BuildContext context, {
  required String label,
  required List<AddAction> actions,
}) async {
  final picked = await showCupertinoModalPopup<AddAction>(
    context: context,
    builder: (sheetContext) => CupertinoActionSheet(
      title: Text(label),
      actions: [
        for (final action in actions)
          CupertinoActionSheetAction(
            onPressed: action.onPressed == null
                ? () {}
                : () => Navigator.of(sheetContext).pop(action),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(action.icon, size: 22),
                const SizedBox(width: 10),
                Text(action.label),
              ],
            ),
          ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.of(sheetContext).pop(),
        child: Text(AppLocalizations.of(context)!.onboardingCancel),
      ),
    ),
  );
  picked?.onPressed?.call();
}

/// The iOS "+" button for a page header. One action runs straight away;
/// several open an action sheet to pick from.
class NavBarAddButton extends StatelessWidget {
  final List<AddAction> actions;

  /// Read by VoiceOver and shown as the action sheet's title.
  final String label;
  final Color? color;

  const NavBarAddButton({
    super.key,
    required this.actions,
    required this.label,
    this.color,
  });

  bool get _enabled => actions.any((action) => action.onPressed != null);

  Future<void> _showActions(BuildContext context) =>
      showAddActionSheet(context, label: label, actions: actions);

  @override
  Widget build(BuildContext context) {
    final onPressed = !_enabled
        ? null
        : actions.length == 1
            ? actions.single.onPressed
            : () => _showActions(context);

    // excludeSemantics drops the CupertinoButton's own tap action, so the
    // node must carry it, or VoiceOver announces a button it can't press.
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        // Apple's minimum tap target.
        minimumSize: const Size.square(44),
        onPressed: onPressed,
        child: Icon(
          CupertinoIcons.add,
          size: 28,
          color: color ?? AppColors.of(context).dirt,
        ),
      ),
    );
  }
}
