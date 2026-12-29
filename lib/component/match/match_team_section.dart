import 'package:flutter/material.dart';
import 'package:kopa/component/button/add_button.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/match/match_team_row.dart';
import 'package:kopa/component/match/nudge_button.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Holdet": who is in, and below them who waits, was left out, has not
/// answered or said no. Leaders pick the team and remind the rest from here.
class MatchTeamSection extends StatelessWidget {
  final MatchTeam team;

  /// Only the count and the title until the squad is there.
  final bool isLoading;

  /// A reminder went out within the last hours.
  final bool isNudged;
  final Future<void> Function() onNudge;
  final VoidCallback onPickTeam;
  final VoidCallback onShowTeam;
  final bool isSavingVisibility;

  /// Null for trainings, which have no loan players.
  final VoidCallback? onAddLoanPlayer;
  final bool isAddingLoanPlayer;
  final ValueChanged<MatchPlayer> onOpenLoanPlayer;
  final DateTime? now;

  const MatchTeamSection({
    super.key,
    required this.team,
    required this.isLoading,
    required this.isNudged,
    required this.onNudge,
    required this.onPickTeam,
    required this.onShowTeam,
    required this.onAddLoanPlayer,
    required this.onOpenLoanPlayer,
    this.isSavingVisibility = false,
    this.isAddingLoanPlayer = false,
    this.now,
  });

  @override
  Widget build(BuildContext context) => Column(
        key: const ValueKey('match-team-section'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _header(context),
          KopaCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
            child: isLoading ? const LoadingIndicator() : _content(context),
          ),
        ],
      );

  Widget _header(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final small = styles.bodyBold.copyWith(
      fontSize: 14,
      height: 1.2,
      letterSpacing: 0,
      fontWeight: FontWeight.w600,
      color: colors.textSecondary,
    );
    final count = team.players.length;
    final showsHiddenTag = team.isHidden && team.isLeader;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      // As high as the tag, so that the card stays put when it comes.
      constraints: const BoxConstraints(minHeight: 28),
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.matchTeamTitle, style: styles.sectionHeader),
              ),
              if (team.isFull || showsHiddenTag)
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: team.isFull ? colors.track : colors.tintOrange,
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(
                      team.isFull
                          ? l10n.matchTeamFull
                          : l10n.matchTeamLeadersOnly,
                      style: small.copyWith(
                        height: 1.1,
                        fontWeight: FontWeight.w700,
                        color: colors.dirt,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (!isLoading)
            Text(
              key: const ValueKey('match-team-count'),
              team.isFull
                  ? l10n.matchTeamPlaces(count, team.match.maxSignups!)
                  : !team.match.coachPicksTeam
                      ? l10n.matchTeamSignedUpCount(count)
                      : team.showsPicked
                          ? l10n.matchSelectedCount(count)
                          : l10n.matchAvailableCount(count),
              style: small,
            ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final players = team.players;
    final missing = team.missingAnswer;
    final addLoanPlayer = onAddLoanPlayer;

    MatchTeamRow row(
      String key,
      String label,
      List<MatchPlayer> players, {
      bool isMissing = false,
      Widget? action,
    }) =>
        MatchTeamRow(
          key: ValueKey('match-team-$key'),
          label: label,
          players: players,
          myId: team.me.id,
          isMissing: isMissing,
          action: action,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (players.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Text(
              l10n.matchTeamNobodyYet,
              style: styles.body.copyWith(color: colors.textSecondary),
            ),
          )
        else
          PlayerGrid(
            players: [
              for (final player in players)
                PlayerGridItem(
                  key: ValueKey('match-team-player-${player.stableId}'),
                  name: player.name,
                  position: player.position,
                  label: team.isMe(player) ? l10n.matchTeamYou : null,
                  onTap:
                      player.isExternal ? () => onOpenLoanPlayer(player) : null,
                ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (team.match.coachPicksTeam && team.isLeader)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: _leaderButtons(l10n, colors),
                ),
              if (team.waitlist.isNotEmpty)
                row('waitlist', l10n.matchAnswerWaitlist, team.waitlist),
              if (team.notPicked.isNotEmpty)
                row(
                  'rest',
                  team.isShownToAll
                      ? l10n.matchAnswerNotSelected
                      : l10n.matchSquadAvailableStatus,
                  team.notPicked,
                ),
              if (missing.isNotEmpty)
                row(
                  'missing',
                  l10n.uiNoResponse,
                  missing,
                  isMissing: true,
                  action: team.canNudgeAt(now ?? DateTime.now())
                      ? NudgeButton(
                          key: const ValueKey('match-nudge'),
                          isSent: isNudged,
                          onPressed: onNudge,
                        )
                      : null,
                ),
              if (team.declined.isNotEmpty)
                row('declined', l10n.matchAnswerOut, team.declined),
              if (addLoanPlayer != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AddButton(
                    key: const ValueKey('match-add-external-player'),
                    label: l10n.externalPlayerTitle,
                    onPressed: isAddingLoanPlayer ? null : addLoanPlayer,
                  ),
                ),
              if (addLoanPlayer == null) const SizedBox(height: 4),
            ],
          ),
        ),
      ],
    );
  }

  Widget _leaderButtons(AppLocalizations l10n, AppColors colors) {
    if (!team.isPicked) {
      return Button(
        key: const ValueKey('match-pick-team'),
        width: double.infinity,
        buttonText: l10n.matchTeamPick,
        onPressed: onPickTeam,
      );
    }
    final edit = Button(
      key: const ValueKey('match-pick-team'),
      width: double.infinity,
      buttonText: l10n.matchTeamEdit,
      variant: ButtonVariant.secondary,
      backgroundColor: colors.background,
      onPressed: onPickTeam,
    );
    if (!team.isHidden) return edit;
    return Row(
      spacing: 8,
      children: [
        Expanded(flex: 10, child: edit),
        Expanded(
          flex: 16,
          child: Button(
            key: const ValueKey('match-show-team'),
            width: double.infinity,
            buttonText: l10n.matchTeamShow,
            loading: isSavingVisibility,
            onPressed: onShowTeam,
          ),
        ),
      ],
    );
  }
}
