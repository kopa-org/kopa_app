import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/button/text_action.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/page/match/after_match/entrance.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Hvem scorede?", and for each goal "Hvem lagde op?".
class GoalsStep extends StatelessWidget {
  final AfterMatchState state;
  final AfterMatchCubit cubit;
  final String? error;

  const GoalsStep({
    super.key,
    required this.state,
    required this.cubit,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final asking = state.asking;
    final players = state.scorers;
    final scorer = asking == null ? null : state.goals[asking].scorer;
    final assist = asking == null ? null : state.goals[asking].assist;

    return StepLayout(
      error: error,
      actions: asking == null
          ? _scoringActions(context, l10n)
          : [
              Entrance(
                key: ValueKey('actions-$asking'),
                duration: const Duration(milliseconds: 350),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    if (!state.askingFresh)
                      TextAction(
                        key: const ValueKey('after-match-remove-goal'),
                        text: l10n.afterMatchRemoveGoal,
                        destructive: true,
                        onPressed: cubit.removeEditedGoal,
                      )
                    else if (state.goals.length < state.own)
                      TextAction(
                        key: const ValueKey('after-match-skip-assists'),
                        text: l10n.afterMatchSkipAssists,
                        onPressed: cubit.stopAskingForAssists,
                      ),
                    TallAction(
                      child: Button(
                        key: const ValueKey('after-match-no-assist'),
                        buttonText: l10n.afterMatchNoAssist,
                        variant: ButtonVariant.secondary,
                        width: double.infinity,
                        onPressed: cubit.noAssist,
                      ),
                    ),
                  ],
                ),
              ),
            ],
      children: [
        Entrance(
          key: ValueKey('heading-$asking'),
          duration: const Duration(milliseconds: 350),
          child: scorer == null
              ? StepHeading(
                  title: l10n.afterMatchScorerTitle,
                  subtitle: l10n.afterMatchScorerHint,
                )
              : StepHeading(
                  title: l10n.afterMatchAssistTitle,
                  subtitle: l10n.afterMatchAssistHint(
                    shortNameOf(scorer, players),
                  ),
                ),
        ),
        StatusCard(
          onUndo: state.busy || (state.goals.isEmpty && asking == null)
              ? null
              : cubit.undoGoal,
          child: _Goals(state: state, onEdit: cubit.editGoal),
        ),
        PlayerGrid.large(
          players: [
            for (final player in players)
              PlayerGridItem(
                key: ValueKey('after-match-player-${player.stableId}'),
                name: player.name,
                position: player.position,
                label: shortNameOf(player, players),
                selected: assist?.stableId == player.stableId,
                enabled: scorer?.stableId != player.stableId,
                badge: asking == null ? _goalsBy(player.stableId) : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  cubit.tapScorer(player);
                },
              ),
          ],
        ),
      ],
    );
  }

  int? _goalsBy(int id) {
    final count =
        state.goals.where((goal) => goal.scorer.stableId == id).length;
    return count == 0 ? null : count;
  }

  List<Widget> _scoringActions(BuildContext context, AppLocalizations l10n) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return [
      if (state.assistsOff)
        TextAction(
          key: const ValueKey('after-match-ask-assists'),
          text: l10n.afterMatchAskAssists,
          onPressed: cubit.askForAssistsAgain,
        )
      else
        Text(
          l10n.afterMatchLaterHint,
          textAlign: TextAlign.center,
          style:
              styles.body3.copyWith(color: AppColors.of(context).textSecondary),
        ),
      const SizedBox(height: 10),
      TallAction(
        child: Button(
          key: const ValueKey('after-match-save-goals'),
          buttonText: state.goalsWithoutName == 0
              ? l10n.afterMatchContinue
              : l10n.afterMatchContinueUnnamed(state.goalsWithoutName),
          width: double.infinity,
          loading: state.busy,
          enabled: !state.hasTooManyGoals,
          onPressed: cubit.saveGoals,
        ),
      ),
    ];
  }
}

/// One ball for each goal, filled when it has a scorer, and a line saying
/// how far they are.
class _Goals extends StatelessWidget {
  final AfterMatchState state;
  final ValueChanged<int> onEdit;

  const _Goals({required this.state, required this.onEdit});

  String _describe(AppLocalizations l10n, AfterMatchGoal goal) {
    final scorer = shortNameOf(goal.scorer, state.scorers);
    final assist = goal.assist;
    return assist == null
        ? l10n.afterMatchGoalNoAssist(scorer)
        : l10n.afterMatchGoalWithAssist(
            scorer, shortNameOf(assist, state.scorers));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final goals = state.goals;
    final asking = state.asking;
    final last = state.lastGoal;
    final balls = goals.length > state.own ? goals.length : state.own;

    final line = asking != null
        ? l10n.afterMatchGoalOf(asking + 1, balls)
        : state.hasTooManyGoals
            ? l10n.afterMatchTooManyGoals(
                goals.length, state.own, goals.length - state.own)
            : last != null && last < goals.length
                ? _describe(l10n, goals[last])
                : l10n.afterMatchGoalsGiven(goals.length, state.own);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The balls keep 8 px between them; the taps meet in the middle.
        Transform.translate(
          offset: const Offset(-4, 0),
          child: Wrap(
            children: [
              for (var i = 0; i < balls; i++)
                _Ball(
                  key: ValueKey('after-match-ball-$i'),
                  goal: i < goals.length ? goals[i] : null,
                  asked: i == asking,
                  label: i < goals.length
                      ? l10n.afterMatchBallGiven(
                          i + 1, _describe(l10n, goals[i]))
                      : l10n.afterMatchBallEmpty(i + 1),
                  onTap: i < goals.length ? () => onEdit(i) : null,
                ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            line,
            style: styles.body3.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: state.hasTooManyGoals && asking == null
                  ? colors.errorForeground
                  : colors.dirt,
            ),
          ),
        ),
      ],
    );
  }
}

class _Ball extends StatelessWidget {
  final AfterMatchGoal? goal;
  final bool asked;
  final String label;
  final VoidCallback? onTap;

  const _Ball({
    super.key,
    required this.goal,
    required this.asked,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final goal = this.goal;
    final assist = goal?.assist;

    return Semantics(
      button: goal != null,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 48,
          child: Center(
            child: goal == null
                ? const PlayerCircle.missing(initials: '', size: 32)
                : Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: asked ? colors.dirt : AppColors.transparent,
                            width: 3,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                        child: PlayerCircle.forName(
                          goal.scorer.name,
                          position: goal.scorer.position,
                          size: 32,
                        ),
                      ),
                      if (assist != null)
                        Positioned(
                          right: -5,
                          bottom: -5,
                          child: PlayerCircle(
                            initials: '',
                            position: assist.position,
                            size: 14,
                            borderColor: colors.surface,
                            borderWidth: 2,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
