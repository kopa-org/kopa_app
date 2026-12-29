import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/page/match/after_match/vote_board.dart';

/// "Kampens spiller?"
class VoteStep extends StatelessWidget {
  final AfterMatchState state;
  final AfterMatchCubit cubit;
  final String? error;

  const VoteStep({
    super.key,
    required this.state,
    required this.cubit,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final leaders = [
      for (final player in state.leaders)
        shortNameOf(player, state.participants),
    ];

    return StepLayout(
      error: error,
      actions: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              flex: 10,
              child: TallAction(
                child: Button(
                  key: const ValueKey('after-match-skip-vote'),
                  buttonText: l10n.afterMatchSkip,
                  variant: ButtonVariant.secondary,
                  enabled: !state.busy,
                  onPressed: cubit.skipVote,
                ),
              ),
            ),
            Expanded(
              flex: 16,
              child: TallAction(
                child: Button(
                  key: const ValueKey('after-match-save-vote'),
                  buttonText: switch (leaders) {
                    [] => l10n.afterMatchPickPlayer,
                    [final one] => l10n.afterMatchCrown(one),
                    [final one, final two] =>
                      l10n.afterMatchCrown(l10n.afterMatchAnd(one, two)),
                    _ => l10n.afterMatchCrownMany(leaders.length),
                  },
                  enabled: leaders.isNotEmpty,
                  loading: state.busy,
                  onPressed: cubit.saveVotes,
                ),
              ),
            ),
          ],
        ),
      ],
      children: [
        StepHeading(
          title: l10n.afterMatchVoteTitle,
          subtitle: l10n.afterMatchVoteHint,
        ),
        VoteBoard(
          players: state.participants,
          votes: state.voteCounts,
          onVote: cubit.vote,
          onUndo: state.busy ? null : cubit.undoVote,
        ),
      ],
    );
  }
}
