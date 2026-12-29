import 'package:flutter/material.dart';
import 'package:kopa/component/button/orange_pill.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';

/// One thing waiting for the team leader, with the button that settles it.
class HomeTask {
  final KopaIcons icon;
  final String title;
  final String detail;
  final String action;
  final VoidCallback onAction;

  const HomeTask({
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    required this.onAction,
  });
}

/// What waits for [user]: results to enter, own fines to pay and players who
/// want to join. Empty for anyone but a leader, as players have nothing here
/// that the leader does not already remind them of.
List<HomeTask> homeTasksFor(
  AppLocalizations l10n, {
  required UserDetails user,
  required List<MatchDetails> missingResults,
  required FineBoxDetails? fineBox,
  required int pendingJoinRequests,
  required ValueChanged<MatchDetails> onEnterResult,
  required VoidCallback onPay,
  required VoidCallback onJoinRequests,
}) {
  if (!user.canManageTeam) return const [];

  final unpaid = [
    for (final player in fineBox?.userFineDetails ?? const [])
      if (player.userDetails.id == user.id)
        for (final fine in player.fineDetailsList)
          if (!fine.hasBeenPaid) fine,
  ];
  final owed = unpaid.fold<double>(0, (sum, fine) => sum + fine.owedAmount);

  return [
    // The rest show up as these are entered.
    for (final match in missingResults.take(3))
      HomeTask(
        icon: KopaIcons.scoreboard,
        title: l10n
            .homeTaskResult(match.opponentName(user.teamDetails?.title) ?? '?'),
        detail: DateHelper.getFormattedMatchDate(match.date),
        action: l10n.matchEnterResult,
        onAction: () => onEnterResult(match),
      ),
    if (owed > 0)
      HomeTask(
        icon: KopaIcons.coin,
        title: l10n.homeTaskDebt(l10n.amountKroner(owed.round())),
        detail: unpaid.length == 1
            ? unpaid.single.fineTypeDetails.title
            : l10n.homeTaskFines(unpaid.length),
        action: l10n.homeTaskPay,
        onAction: onPay,
      ),
    if (pendingJoinRequests > 0)
      HomeTask(
        icon: KopaIcons.addPlayer,
        title: l10n.homeTaskJoin(pendingJoinRequests),
        detail: l10n.homeTaskJoinHint,
        action: l10n.homeTaskReply,
        onAction: onJoinRequests,
      ),
  ];
}

class HomeTasksCard extends StatelessWidget {
  final List<HomeTask> tasks;

  const HomeTasksCard({super.key, required this.tasks});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return KopaCard(
      key: const ValueKey('home-tasks'),
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      child: Column(
        children: [
          for (final (i, task) in tasks.indexed)
            Container(
              constraints: const BoxConstraints(minHeight: 68),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                border: i == tasks.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: colors.background)),
              ),
              child: Row(
                spacing: 12,
                children: [
                  KopaIcon(task.icon, size: 24, color: colors.dirt),
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: sizedText(context, 16, FontWeight.w600,
                                height: 1.25),
                          ),
                          Text(
                            task.detail,
                            style: sizedText(context, 14, FontWeight.w400,
                                height: 1.4, color: colors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  OrangePill(
                    text: task.action,
                    semanticLabel: '${task.action}. ${task.title}',
                    onPressed: task.onAction,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
