import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/card/player_positions_card.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/match/player_formation.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// 7 or 11 a side: what the match says, otherwise what the team plays.
int lineupPlayerCount(MatchDetails match, UserDetails user) {
  final count = match.teamPlayerCount;
  if (count == 7 || count == 11) return count;
  return user.teamDetails?.playerCount == 11 ? 11 : 7;
}

/// "Opstilling": the players who have been given a place on the pitch.
///
/// Only saved places count: somebody who just signed up is on the bench, not
/// in the line-up. While a picked team is held back, so is the line-up.
class MatchLineupSection extends StatelessWidget {
  final MatchTeam team;

  /// Null while the match is still loading.
  final VoidCallback? onEdit;

  const MatchLineupSection({super.key, required this.team, this.onEdit});

  /// Why there is no line-up to see or change yet, or null when there can be.
  static String? blockedReason(MatchTeam team, AppLocalizations l10n) {
    if (!team.match.coachPicksTeam ||
        team.showsPicked ||
        team.match.hasMatchBeenPlayed) {
      return null;
    }
    return team.isLeader
        ? l10n.matchLineupPickFirst
        : l10n.matchLineupWaitingTeam;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final match = team.match;
    final formation = PlayerFormation.fromString(
      match.formation,
      playerCount: lineupPlayerCount(match, team.me),
    );

    final starters = List<MatchPlayer?>.filled(formation.slots.length, null);
    final bench = <MatchPlayer>[];
    final waiting = {for (final a in match.waitlist) a.id};
    void place(MatchPlayer player, int? slot, {bool isInMatch = true}) {
      if (slot != null && slot >= 0 && slot < starters.length) {
        starters[slot] = player;
      } else if (isInMatch) {
        bench.add(player);
      }
    }

    for (final attendance in match.attendingAttendanceDetails) {
      place(
        MatchPlayer.user(attendance.userDetails),
        attendance.lineupSlot,
        isInMatch: match.coachPicksTeam
            ? attendance.isSelected == true
            : !waiting.contains(attendance.id),
      );
    }
    for (final player in match.externalPlayerDetailsList ?? const []) {
      place(MatchPlayer.external(player), player.lineupSlot);
    }

    final blocked = blockedReason(team, l10n);
    final hasLineup = blocked == null && starters.any((p) => p != null);
    final onEdit = this.onEdit;

    return Column(
      key: const ValueKey('match-lineup-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [
        SectionHeader(
          title: l10n.matchLineupTitle,
          trailing: hasLineup
              ? Text(
                  formation.label,
                  style: styles.bodyBold.copyWith(
                    fontSize: 14,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w600,
                    color: colors.textSecondary,
                  ),
                )
              : null,
        ),
        PlayerPositionsCard(
          formation: formation,
          starters: starters,
          bench: bench,
          emptyText: hasLineup ? null : blocked ?? l10n.matchLineupNone,
          emptyAction: blocked == null && onEdit != null
              ? Button(
                  key: const ValueKey('match-lineup-create'),
                  buttonText: l10n.matchMenuEditLineup,
                  variant: ButtonVariant.secondary,
                  backgroundColor: colors.background,
                  onPressed: onEdit,
                )
              : null,
        ),
      ],
    );
  }
}
