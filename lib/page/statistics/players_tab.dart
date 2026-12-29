import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/card/tint_tile.dart';
import 'package:kopa/component/chip/filter_chips.dart';
import 'package:kopa/component/player/hanging_shirt.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/spacing.dart';

/// The colours of one of the numbers: behind the shirts, the bars, and the
/// big numbers.
({Color tint, Color bar, Color ink}) _look(
  AppColors colors,
  PlayerMetric metric,
) =>
    switch (metric) {
      PlayerMetric.goals => (
          tint: colors.tintBlue,
          bar: colors.infoForeground,
          ink: colors.infoForeground,
        ),
      PlayerMetric.assists => (
          tint: colors.tintGreen,
          bar: colors.grass,
          ink: colors.grass,
        ),
      PlayerMetric.matches => (
          tint: colors.tintOrange,
          bar: colors.sunset,
          ink: colors.orangeForeground,
        ),
      PlayerMetric.votes => (
          tint: colors.tintPurple,
          bar: colors.votes,
          ink: colors.votesForeground,
        ),
      PlayerMetric.playerOfTheMatch => (
          tint: colors.tintYellow,
          bar: colors.cardYellow,
          ink: colors.dirt,
        ),
      PlayerMetric.cards => (
          tint: colors.tintRed,
          bar: colors.errorForeground,
          ink: colors.errorForeground,
        ),
    };

/// Everybody on the team by one number: the first three on hangers, the rest
/// in a list.
class PlayersTab extends StatelessWidget {
  final SeasonStats stats;
  final PlayerMetric metric;
  final ValueChanged<PlayerMetric> onMetricChanged;

  const PlayersTab({
    super.key,
    required this.stats,
    required this.metric,
    required this.onMetricChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final look = _look(context.colors, metric);
    final ranking = stats.ranking(metric);
    // Nobody hangs on the rail for a zero.
    final top = ranking.take(3).where((row) => row.value > 0).toList();
    final rest = ranking.skip(top.length).toList();
    final names = [for (final player in stats.players) player.name];
    String nameOf(StatPlayer player) => player.id == stats.userId
        ? l10n.statisticsYou
        : shortNameAmong(player.name, names);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterChips(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          labels: [
            l10n.matchTimelineGoal,
            l10n.statisticsAssists,
            l10n.navMatches,
            l10n.uiVotes,
            l10n.matchPollTitle,
            l10n.uiCards,
          ],
          selectedIndex: metric.index,
          onSelected: (i) => onMetricChanged(PlayerMetric.values[i]),
        ),
        const SizedBox(height: Spacing.itemGap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: _TopThree(
            metric: metric,
            top: top,
            nameOf: nameOf,
            tint: look.tint,
            ink: look.ink,
          ),
        ),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: Spacing.itemGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: KopaCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  for (final row in rest)
                    _PlayerRow(
                      key: ValueKey('statistics-player-${row.player.id}'),
                      row: row,
                      name: nameOf(row.player),
                      metric: metric,
                      best: ranking.first.value,
                      bar: look.bar,
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// "1 gult, 1 rødt", without what there is none of.
String _bookings(AppLocalizations l10n, PlayerTotals totals) => [
      if (totals.yellow > 0) l10n.statisticsYellowCount(totals.yellow),
      if (totals.red > 0) l10n.statisticsRedCount(totals.red),
    ].join(', ');

class _TopThree extends StatelessWidget {
  final PlayerMetric metric;
  final List<RankedPlayer> top;
  final String Function(StatPlayer player) nameOf;
  final Color tint;
  final Color ink;

  const _TopThree({
    required this.metric,
    required this.top,
    required this.nameOf,
    required this.tint,
    required this.ink,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final winners = top.where((row) => row.placing.rank == 1).length;
    // Second, first, third, with the first in the middle.
    final order = [
      if (top.length > 1) (top[1], 0),
      if (top.isNotEmpty) (top[0], 1),
      if (top.length > 2) (top[2], 2),
    ];

    return AnimatedContainer(
      duration: context.motion(350),
      clipBehavior: Clip.antiAlias,
      constraints: const BoxConstraints(minHeight: 286),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.floatingShadow,
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(top: 18, left: 0, right: 0, child: ShirtRail()),
          if (top.isEmpty)
            SizedBox(
              height: 286,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
                  child: Text(
                    AppLocalizations.of(context)!.statisticsNoneInSeason,
                    textAlign: TextAlign.center,
                    style: context.text(20, weight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 24, 12, 18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 244),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final place in order)
                        Expanded(
                          child:
                              _onHanger(context, place.$1, place.$2, winners),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _onHanger(
    BuildContext context,
    RankedPlayer row,
    int order,
    int winners,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final width = row.placing.rank > 1 ? 94.0 : (winners > 1 ? 110.0 : 130.0);

    return MergeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: width / PlayerShirt.aspectRatio + HangingShirt.hookHeight,
            // The winner's shirt is wider than a third of a small phone.
            child: OverflowBox(
              maxWidth: width,
              child: ExcludeSemantics(
                child: HangingShirt(
                  // A new number swings the shirts again.
                  key: ValueKey('${metric.name}-${row.player.id}'),
                  name: row.player.name,
                  position: row.player.position,
                  width: width,
                  delay: Duration(milliseconds: 90 * order),
                ),
              ),
            ),
          ),
          const Spacer(),
          const SizedBox(height: Spacing.sm),
          BigNumber('${row.value}', size: 44, color: ink),
          const SizedBox(height: 6),
          Text(
            nameOf(row.player),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: context.text(16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              metric == PlayerMetric.cards
                  ? _bookings(l10n, row.totals)
                  : placingLabel(l10n, row.placing),
              textAlign: TextAlign.center,
              style: context.text(14, weight: FontWeight.w600, height: 1.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  final RankedPlayer row;
  final String name;
  final PlayerMetric metric;
  final int best;
  final Color bar;

  const _PlayerRow({
    super.key,
    required this.row,
    required this.name,
    required this.metric,
    required this.best,
    required this.bar,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cards = metric == PlayerMetric.cards;
    final bookings = cards ? _bookings(l10n, row.totals) : '';

    return Semantics(
      container: true,
      label: '${placingLabel(l10n, row.placing)}, $name, ${row.value}'
          '${bookings.isEmpty ? '' : ', $bookings'}',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          spacing: Spacing.itemGap,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 24),
              child: Text(
                '${row.placing.rank}.',
                style: context.text(
                  14,
                  weight: FontWeight.w600,
                  color: context.colors.textSecondary,
                ),
              ),
            ),
            PlayerCircle.forName(
              row.player.name,
              position: row.player.position,
              size: 40,
            ),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text(16, weight: FontWeight.w600),
              ),
            ),
            if (cards)
              _CardFan(totals: row.totals)
            else
              SizedBox(
                width: 96,
                child: StatBar(
                  fraction: best == 0 ? 0 : row.value / best,
                  color: bar,
                ),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 24),
              child: Text(
                '${row.value}',
                textAlign: TextAlign.end,
                style: context.text(20, weight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The player's cards side by side, closer together when there are many.
class _CardFan extends StatelessWidget {
  final PlayerTotals totals;

  const _CardFan({required this.totals});

  @override
  Widget build(BuildContext context) {
    final count = totals.cards;
    if (count == 0) return const SizedBox.shrink();
    const width = 18 * 20 / 28;
    final step =
        count < 2 ? 0.0 : ((96 - width) / (count - 1)).clamp(2.0, width + 4);
    return SizedBox(
      width: width + step * (count - 1),
      height: 18,
      child: Stack(
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: i * step,
              child: BookingCard(red: i >= totals.yellow, height: 18),
            ),
        ],
      ),
    );
  }
}
