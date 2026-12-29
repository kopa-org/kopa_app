import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/card/tint_tile.dart';
import 'package:kopa/component/home/home_statistics.dart';
import 'package:kopa/component/match/match_outcome_text.dart';
import 'package:kopa/component/match/team_rows.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';

/// The last match played: the score, who was player of the match, and what
/// the signed-in user did in it. Parts nothing is known about are left out.
class LatestMatchCard extends StatelessWidget {
  final MatchDetails match;
  final TeamDetails? ownTeam;

  /// The user's own numbers, or null when they did not play.
  final MatchLogPlayer? ownNumbers;

  /// In form points for the match, or null without that feature.
  final double? formPoints;
  final TeamRank? formRank;

  final VoidCallback onOpenMatch;
  final VoidCallback onOpenStatistics;
  final VoidCallback onOpenInForm;

  const LatestMatchCard({
    super.key,
    required this.match,
    required this.ownTeam,
    this.ownNumbers,
    this.formPoints,
    this.formRank,
    required this.onOpenMatch,
    required this.onOpenStatistics,
    required this.onOpenInForm,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final poll = match.matchPollDetails;
    final numbers = ownNumbers;
    final points = formPoints;
    final hasWinner = poll != null && poll.winningVotes.isNotEmpty;

    return KopaCard(
      key: const ValueKey('home-latest-match'),
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: InkWell(
              onTap: onOpenMatch,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  spacing: 10,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            DateHelper.getFormattedMatchDate(match.date),
                            style: sizedText(context, 14, FontWeight.w600,
                                height: 1.4, color: colors.textSecondary),
                          ),
                        ),
                        MatchOutcomeText(match: match, ownTeam: ownTeam?.title),
                      ],
                    ),
                    TeamRows(match: match, ownTeam: ownTeam),
                  ],
                ),
              ),
            ),
          ),
          if (hasWinner)
            _TintRow(
              key: const ValueKey('home-player-of-the-match'),
              color: colors.tintYellow,
              title: l10n.matchPollTitle,
              detail: _votes(l10n, poll),
              onTap: onOpenMatch,
              trailing: _winner(context, poll),
            ),
          if (numbers != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
              child: Text(
                l10n.homePersonalStats,
                style: sizedText(context, 14, FontWeight.w700),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    for (final tile in _tiles(l10n, colors, numbers))
                      Expanded(child: tile),
                  ],
                ),
              ),
            ),
          ],
          if (points != null) ...[
            const SizedBox(height: 6),
            _TintRow(
              key: const ValueKey('home-match-form'),
              color: colors.tintOrange,
              title: l10n.homeStatForm,
              detail: formRank?.label(l10n),
              onTap: onOpenInForm,
              trailing: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  signedNumber(l10n, points),
                  maxLines: 1,
                  style: sizedText(context, 36, FontWeight.w800,
                      height: 1, spacing: -1.2),
                ),
              ),
            ),
          ],
          if (hasWinner || numbers != null || points != null)
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  List<Widget> _tiles(
    AppLocalizations l10n,
    AppColors colors,
    MatchLogPlayer numbers,
  ) {
    final booked = numbers.yellow + numbers.red > 0;
    return [
      TintTile(
        color: colors.tintBlue,
        value: '${numbers.goals}',
        label: l10n.homeStatGoals,
        onTap: onOpenStatistics,
      ),
      TintTile(
        color: colors.tintGreen,
        value: '${numbers.assists}',
        label: l10n.homeStatAssists,
        onTap: onOpenStatistics,
      ),
      TintTile(
        color: colors.tintPurple,
        value: '${numbers.votes}',
        label: l10n.homeStatVoteCount(numbers.votes),
        onTap: onOpenStatistics,
      ),
      TintTile(
        color: colors.tintRed,
        value: booked ? null : '0',
        label: l10n.homeStatCards,
        onTap: onOpenStatistics,
        child: booked
            ? Semantics(
                label: l10n.homeCardsSplit(numbers.yellow, numbers.red),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    spacing: 6,
                    children: [
                      for (var i = 0; i < numbers.yellow; i++)
                        const BookingCard(red: false),
                      for (var i = 0; i < numbers.red; i++)
                        const BookingCard(red: true),
                    ],
                  ),
                ),
              )
            : null,
      ),
    ];
  }

  String _votes(AppLocalizations l10n, MatchPollDetails poll) =>
      l10n.homeVotesOf(
        poll.winningVotes.first.numberOfVotes,
        poll.matchPollUserVotesDetails
            .fold(0, (sum, vote) => sum + vote.numberOfVotes),
      );

  Widget _winner(BuildContext context, MatchPollDetails poll) {
    final colors = AppColors.of(context);
    final names = [
      for (final vote in poll.winningVotes)
        if (vote.userName ?? vote.externalPlayerName case final name?) name,
    ];
    if (names.isEmpty) names.add(poll.winnerName);
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        spacing: 8,
        children: [
          // Two circles and two names do not fit; a tie shows the names.
          if (names.length == 1)
            PlayerCircle.forName(
              names.single,
              position: poll.playerOfTheMatchDetails?.position,
              size: 32,
              borderColor: colors.surface,
              borderWidth: 2,
            ),
          Text(
            names.map(firstNameOf).join(' & '),
            style: sizedText(context, 24, FontWeight.w800,
                height: 1, spacing: -.8),
          ),
        ],
      ),
    );
  }
}

/// A coloured row inside the card: what it is on the left, the answer large
/// on the right.
class _TintRow extends StatelessWidget {
  final Color color;
  final String title;
  final String? detail;
  final Widget trailing;
  final VoidCallback onTap;

  const _TintRow({
    super.key,
    required this.color,
    required this.title,
    required this.detail,
    required this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: MergeSemantics(
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 3,
                        children: [
                          Text(
                            title,
                            style: sizedText(context, 14, FontWeight.w600),
                          ),
                          if (detail case final detail?)
                            Text(
                              detail,
                              style: sizedText(context, 14, FontWeight.w400,
                                  color: AppColors.of(context).textSecondary),
                            ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Align(
                          alignment: Alignment.centerRight,
                          heightFactor: 1,
                          child: trailing,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
