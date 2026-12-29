import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Votes for the player of the match on one phone: one tap is one vote. A
/// ring marks whoever leads, everybody when it is a tie.
class VoteBoard extends StatelessWidget {
  final List<MatchPlayer> players;

  /// Votes by [MatchPlayer.stableId].
  final Map<int, int> votes;
  final ValueChanged<MatchPlayer> onVote;
  final VoidCallback? onUndo;

  const VoteBoard({
    super.key,
    required this.players,
    required this.votes,
    required this.onVote,
    required this.onUndo,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final total = votes.values.fold(0, (sum, count) => sum + count);
    final top = votes.values.fold(0, (a, b) => a > b ? a : b);

    return Column(
      spacing: 24,
      children: [
        StatusCard(
          onUndo: total == 0 ? null : onUndo,
          child: Semantics(
            liveRegion: true,
            child: Text(
              l10n.matchPollVoteCount(total),
              style: styles.bodyBold.copyWith(letterSpacing: 0),
            ),
          ),
        ),
        PlayerGrid.large(
          players: [
            for (final player in players)
              PlayerGridItem(
                key: ValueKey('after-match-player-${player.stableId}'),
                name: player.name,
                position: player.position,
                label: shortNameOf(player, players),
                badge: votes[player.stableId],
                selected: top > 0 && votes[player.stableId] == top,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onVote(player);
                },
              ),
          ],
        ),
      ],
    );
  }
}
