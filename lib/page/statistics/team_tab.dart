import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/card/tint_tile.dart';
import 'package:kopa/component/chip/filter_chips.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/component/standings/standings_preview_card.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/theme/spacing.dart';

MatchResultStatus _resultOf(MatchLogEntry match) =>
    MatchResultStatus.fromScores(
      teamScore: match.ownScore,
      opponentScore: match.opponentScore,
    );

/// The team's season, with every match or only those with or without the
/// user.
class TeamTab extends StatefulWidget {
  final SeasonStats stats;

  /// Shown at the end when the team plays in a DBU pool.
  final DbuStandings? standings;
  final UserDetails? user;

  const TeamTab({
    super.key,
    required this.stats,
    this.standings,
    this.user,
  });

  @override
  State<TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<TeamTab> {
  MatchFilter _filter = MatchFilter.all;

  /// The match tapped in the chart; the latest in the filter until then.
  int? _eventId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stats = widget.stats;
    final summary = stats.summary(_filter);
    final standings = widget.standings;
    final user = widget.user;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (stats.userId != null) ...[
          FilterChips(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            labels: [
              l10n.statisticsFilterAll,
              l10n.statisticsFilterWithYou,
              l10n.statisticsFilterWithoutYou,
            ],
            selectedIndex: _filter.index,
            onSelected: (i) => setState(() {
              _filter = MatchFilter.values[i];
              _eventId = null;
            }),
          ),
          const SizedBox(height: Spacing.itemGap),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: summary.played == 0
              ? _NoMatches(filter: _filter)
              : _Summary(summary: summary),
        ),
        if (summary.played > 0) ...[
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: Column(
              children: [
                SectionHeader(title: l10n.statisticsGoalsByMatch),
                RiseIn(
                  delay: 80,
                  child: _GoalsByMatch(
                    stats: stats,
                    summary: summary,
                    filter: _filter,
                    eventId: _eventId,
                    onSelected: (match) =>
                        setState(() => _eventId = match.eventId),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (standings != null && standings.rows.isNotEmpty && user != null) ...[
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: Column(
              children: [
                SectionHeader(title: l10n.uiStandings),
                StandingsPreviewCard(standings: standings, currentUser: user),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _NoMatches extends StatelessWidget {
  final MatchFilter filter;

  const _NoMatches({required this.filter});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return KopaCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(Spacing.lg),
      child: Text(
        filter == MatchFilter.withoutMe
            ? l10n.statisticsPlayedAll
            : l10n.statisticsPlayedNone,
        textAlign: TextAlign.center,
        style: context.text(16, height: 1.4),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final TeamSummary summary;

  const _Summary({required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;

    Widget tile(String label, String value) => Expanded(
          child: TintTile(
            color: colors.surface,
            label: label,
            value: value,
            large: true,
            valueSize: 44,
          ),
        );

    return Column(
      spacing: Spacing.sm,
      children: [
        RiseIn(child: _ResultsCard(summary: summary)),
        const SizedBox(height: Spacing.sm - 4),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.sm,
            children: [
              tile(
                l10n.statisticsGoalDifference,
                statSigned(summary.goalDifference),
              ),
              tile(l10n.statisticsCleanSheets, '${summary.cleanSheets}'),
            ],
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: Spacing.sm,
            children: [
              tile(
                l10n.statisticsScoredAverage,
                statDecimal(summary.averageFor),
              ),
              tile(
                l10n.statisticsConcededAverage,
                statDecimal(summary.averageAgainst),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Points, won, drawn and lost, and the latest five.
class _ResultsCard extends StatelessWidget {
  final TeamSummary summary;

  const _ResultsCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final results = [
      (MatchResultStatus.win, summary.wins, l10n.statisticsWon),
      (MatchResultStatus.draw, summary.draws, l10n.statisticsDrawn),
      (MatchResultStatus.loss, summary.losses, l10n.statisticsLost),
    ];

    return KopaCard(
      key: const ValueKey('statistics-team-card'),
      borderRadius: 20,
      padding: EdgeInsets.zero,
      clip: true,
      boxShadow: [
        BoxShadow(
          color: colors.floatingShadow,
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Container(
              color: colors.lightGrass,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Row(
                spacing: 14,
                children: [
                  BigNumber('${summary.points}', size: 80),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.statisticsPoints,
                          style: context.text(
                            20,
                            weight: FontWeight.w700,
                            height: 1.2,
                            spacing: -.6,
                          ),
                        ),
                        Text(
                          l10n.statisticsInMatches(summary.played),
                          style: context.text(14, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 12,
                  child: Row(
                    spacing: 4,
                    children: [
                      for (final (result, count, _) in results)
                        if (count > 0)
                          Expanded(
                            flex: count,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: result.colors(colors).$1,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (final (result, count, label) in results)
                      MergeSemantics(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: ResultLetterBadge(
                                result: result,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text.rich(
                                TextSpan(children: [
                                  TextSpan(
                                    text: '$count',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(text: ' $label'),
                                ]),
                                style:
                                    context.text(16, weight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, thickness: 1, color: colors.track),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: Spacing.sm,
                  runSpacing: Spacing.sm,
                  children: [
                    Text(
                      l10n.statisticsFormTitle,
                      style: context.text(16, weight: FontWeight.w700),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: [
                        for (final match in summary.form)
                          ResultLetterBadge(
                            result: _resultOf(match),
                            size: 32,
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mål, kamp for kamp": scored above the line, conceded below. At most five
/// blocks each way; the rest is a number, so a 13–2 keeps the chart's size.
class _GoalsByMatch extends StatelessWidget {
  static const _mostBlocks = 5;
  static const _blockHeight = 16.0;
  static const _step = 19.0;

  final SeasonStats stats;
  final TeamSummary summary;
  final MatchFilter filter;
  final int? eventId;
  final ValueChanged<MatchLogEntry> onSelected;

  const _GoalsByMatch({
    required this.stats,
    required this.summary,
    required this.filter,
    required this.eventId,
    required this.onSelected,
  });

  static double _heightFor(Iterable<int> goals) {
    final most = goals.fold(1, math.max);
    return math.min(most, _mostBlocks) * _step -
        (_step - _blockHeight) +
        (most > _mostBlocks ? _step : 0) +
        4;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final matches = stats.matches;
    final tapped = matches.indexWhere((match) => match.eventId == eventId);
    final selected =
        tapped >= 0 ? tapped : stats.latestIndex(filter) ?? matches.length - 1;
    final match = matches[selected];
    final up = _heightFor(matches.map((match) => match.ownScore));
    final down = _heightFor(matches.map((match) => match.opponentScore));

    return KopaCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: [
              _Total(
                summary.played,
                l10n.statisticsMatchesUnit(summary.played),
              ),
              _Total(
                summary.goalsFor,
                l10n.statisticsScored,
                color: colors.infoForeground,
              ),
              _Total(
                summary.goalsAgainst,
                l10n.statisticsConceded,
                color: colors.neutralBar,
              ),
            ],
          ),
          const SizedBox(height: 16),
          MatchColumns(
            count: matches.length,
            selected: selected,
            onSelected: (i) => onSelected(matches[i]),
            height: up + down + 2 + 16,
            selectedColor: colors.tintBlue,
            labelOf: (i) =>
                '${matches[i].opponent ?? l10n.inFormUnknownOpponent}, '
                '${statDate(matches[i].date)}, '
                '${matches[i].ownScore}–${matches[i].opponentScore}',
            builder: (context, i, width, appear) => AnimatedOpacity(
              duration: context.motion(300),
              opacity: stats.matchesFilter(matches[i], filter) ? 1 : .18,
              child: _column(context, matches[i], width, appear, up, down),
            ),
          ),
          ChosenMatch(
            leading: ResultLetterBadge(result: _resultOf(match), size: 28),
            title: match.opponent ?? l10n.inFormUnknownOpponent,
            detail: statDate(match.date),
            score: '${match.ownScore}–${match.opponentScore}',
          ),
        ],
      ),
    );
  }

  Widget _column(
    BuildContext context,
    MatchLogEntry match,
    double width,
    double appear,
    double up,
    double down,
  ) {
    final colors = context.colors;

    List<Widget> blocks(int goals, Color color) => [
          for (var i = 0; i < math.min(goals, _mostBlocks); i++)
            ColumnBlock(
              width: width,
              height: _blockHeight,
              radius: 5,
              color: color,
              appear: appear,
            ),
        ];
    Widget more(int goals, Color color) => SizedBox(
          height: _blockHeight,
          child: Text(
            '+${goals - _mostBlocks}',
            textScaler: TextScaler.noScaling,
            style: context.text(
              14,
              weight: FontWeight.w800,
              height: _blockHeight / 14,
              color: color,
            ),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: up,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: _step - _blockHeight,
                children: [
                  if (match.ownScore > _mostBlocks)
                    more(match.ownScore, colors.infoForeground),
                  ...blocks(match.ownScore, colors.infoForeground),
                ],
              ),
            ),
          ),
          Container(height: 2, color: colors.dirt),
          SizedBox(
            height: down,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                spacing: _step - _blockHeight,
                children: [
                  ...blocks(match.opponentScore, colors.neutralBar),
                  if (match.opponentScore > _mostBlocks)
                    more(match.opponentScore, colors.neutralBar),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  final int value;
  final String label;
  final Color? color;

  const _Total(this.value, this.label, {this.color});

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 6,
          children: [
            BigNumber('$value', size: 32, color: color),
            Text(label, style: context.text(14, weight: FontWeight.w600)),
          ],
        ),
      );
}
