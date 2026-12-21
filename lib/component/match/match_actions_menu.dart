import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';

enum _MatchAction { result, delete }

class MatchActionsMenu extends StatelessWidget {
  final bool isTraining;
  final bool hasFinalScore;
  final VoidCallback? onResult;
  final VoidCallback onDelete;

  const MatchActionsMenu({
    super.key,
    required this.isTraining,
    this.hasFinalScore = false,
    this.onResult,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final deleteLabel =
        isTraining ? l10n.eventDeleteTraining : l10n.matchDelete;
    final resultLabel =
        hasFinalScore ? l10n.matchActionsEditResult : l10n.matchFabEnterResult;

    void run(_MatchAction action) {
      switch (action) {
        case _MatchAction.result:
          onResult?.call();
        case _MatchAction.delete:
          onDelete();
      }
    }

    // iOS has no anchored popup menu of this kind; it offers the same
    // choices in an action sheet.
    if (usesCupertinoControls(context)) {
      Future<void> openMenu() async {
        final action = await showAppActionSheet<_MatchAction>(
          context: context,
          cancelLabel: l10n.commonCancel,
          actions: [
            if (onResult != null)
              AppSheetAction(
                key: const ValueKey('match-register-result-action'),
                value: _MatchAction.result,
                label: resultLabel,
              ),
            AppSheetAction(
              key: const ValueKey('delete-match-action'),
              value: _MatchAction.delete,
              label: deleteLabel,
              isDestructive: true,
            ),
          ],
        );
        if (action != null) run(action);
      }

      // The button's own semantics carry no name, so VoiceOver would only
      // say "button"; this node names it and keeps the tap.
      return Semantics(
        button: true,
        label: l10n.matchActionsMore,
        onTap: openMenu,
        excludeSemantics: true,
        child: CupertinoButton(
          key: const ValueKey('match-actions-menu'),
          padding: EdgeInsets.zero,
          minimumSize: const Size.square(44),
          onPressed: openMenu,
          child: SvgPicture.asset(
            'assets/icons/match/more.svg',
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(colors.textPrimary, BlendMode.srcIn),
          ),
        ),
      );
    }

    return PopupMenuButton<_MatchAction>(
      key: const ValueKey('match-actions-menu'),
      tooltip: l10n.matchActionsMore,
      position: PopupMenuPosition.under,
      color: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      icon: SvgPicture.asset(
        'assets/icons/match/more.svg',
        width: 20,
        height: 20,
        colorFilter: ColorFilter.mode(
          colors.textPrimary,
          BlendMode.srcIn,
        ),
      ),
      onSelected: run,
      itemBuilder: (_) => [
        if (onResult != null)
          PopupMenuItem(
            key: const ValueKey('match-register-result-action'),
            value: _MatchAction.result,
            child: Row(children: [
              Icon(Icons.scoreboard_outlined, size: 18, color: colors.dirt),
              const SizedBox(width: 10),
              Flexible(
                child: Text(resultLabel),
              ),
            ]),
          ),
        PopupMenuItem(
          key: const ValueKey('delete-match-action'),
          value: _MatchAction.delete,
          child: Row(children: [
            Icon(CupertinoIcons.delete, size: 18, color: colors.error),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                deleteLabel,
                style: TextStyle(color: colors.error),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}
