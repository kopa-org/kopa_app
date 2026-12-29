import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/card/tint_tile.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/spacing.dart';

/// The user's own season: their numbers, how they compare with a teammate,
/// and what they did match by match.
class PersonalTab extends StatefulWidget {
  final SeasonStats stats;

  /// Opens the list of players for a number.
  final ValueChanged<PlayerMetric> onOpenMetric;

  const PersonalTab({
    super.key,
    required this.stats,
    required this.onOpenMetric,
  });

  @override
  State<PersonalTab> createState() => _PersonalTabState();
}

class _PersonalTabState extends State<PersonalTab> {
  bool _comparing = false;
  int? _mateId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stats = widget.stats;
    final mates = stats.teammates;
    final canCompare = stats.userId != null && mates.isNotEmpty;
    final comparing = _comparing && canCompare;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: SectionHeader(
            title: l10n.statisticsYourSeason,
            trailing: canCompare
                ? _CompareButton(
                    active: comparing,
                    onPressed: () => setState(() => _comparing = !comparing),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 6),
        if (comparing)
          RiseIn(
            child: _Comparison(
              stats: stats,
              mates: mates,
              mate: mates.firstWhere(
                (mate) => mate.id == _mateId,
                orElse: () => mates.first,
              ),
              onSelected: (mate) => setState(() => _mateId = mate.id),
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: _OwnTiles(stats: stats, onOpenMetric: widget.onOpenMetric),
          ),
          const SizedBox(height: Spacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: SectionHeader(title: l10n.statisticsYourMatches),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            child: RiseIn(delay: 200, child: _OwnMatches(stats: stats)),
          ),
        ],
      ],
    );
  }
}

class _CompareButton extends StatelessWidget {
  final bool active;
  final VoidCallback onPressed;

  const _CompareButton({required this.active, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: active,
      child: TextButton(
        key: const ValueKey('statistics-compare'),
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: active ? colors.dirt : colors.surface,
          foregroundColor: active ? colors.white : colors.dirt,
          minimumSize: const Size(48, 44),
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          shape: const StadiumBorder(),
          textStyle: context.text(14, weight: FontWeight.w700),
        ),
        child: Text(AppLocalizations.of(context)!.statisticsCompare),
      ),
    );
  }
}

class _OwnTiles extends StatelessWidget {
  final SeasonStats stats;
  final ValueChanged<PlayerMetric> onOpenMetric;

  const _OwnTiles({required this.stats, required this.onOpenMetric});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final own = stats.totalsOf(stats.userId);

    String? place(PlayerMetric metric) {
      if (stats.bestOf(metric) == 0) return l10n.statisticsNobodyYet;
      final placing = stats.placingOf(stats.userId, metric);
      return placing == null
          ? null
          : l10n.statisticsOnTheTeam(placingLabel(l10n, placing));
    }

    Widget tile(
      PlayerMetric metric,
      Color color,
      String label,
      int delay, {
      String? hint,
      Widget? child,
    }) =>
        RiseIn(
          delay: delay,
          child: TintTile(
            key: ValueKey('statistics-tile-${metric.name}'),
            color: color,
            label: label,
            value: child == null ? '${own.of(metric)}' : null,
            hint: hint ?? place(metric),
            large: true,
            valueSize: 60,
            onTap: () => onOpenMetric(metric),
            child: child,
          ),
        );

    final tiles = [
      tile(PlayerMetric.goals, colors.tintBlue, l10n.matchTimelineGoal, 80),
      tile(PlayerMetric.assists, colors.tintGreen, l10n.statisticsAssists, 140),
      tile(
        PlayerMetric.matches,
        colors.tintOrange,
        l10n.navMatches,
        200,
        hint: l10n.statisticsOutOf(stats.matches.length),
      ),
      tile(PlayerMetric.votes, colors.tintPurple, l10n.uiVotes, 200),
      tile(
        PlayerMetric.playerOfTheMatch,
        colors.tintYellow,
        l10n.matchPollTitle,
        260,
      ),
      tile(
        PlayerMetric.cards,
        colors.tintRed,
        l10n.uiCards,
        320,
        hint: '${l10n.statisticsYellowCount(own.yellow)}, '
            '${l10n.statisticsRedCount(own.red)}',
        // The counts are in the hint; the cards are the picture of it.
        child: ExcludeSemantics(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                const BookingCard(red: false, height: 26),
                const SizedBox(width: 8),
                BigNumber('${own.yellow}', size: 48),
                const SizedBox(width: 14),
                const BookingCard(red: true, height: 26),
                const SizedBox(width: 8),
                BigNumber('${own.red}', size: 48),
              ],
            ),
          ),
        ),
      ),
    ];

    return Column(
      spacing: Spacing.sm,
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Spacing.sm,
              children: [
                Expanded(child: tiles[i]),
                Expanded(child: tiles[i + 1]),
              ],
            ),
          ),
      ],
    );
  }
}

class _Comparison extends StatelessWidget {
  final SeasonStats stats;
  final List<StatPlayer> mates;
  final StatPlayer mate;
  final ValueChanged<StatPlayer> onSelected;

  const _Comparison({
    required this.stats,
    required this.mates,
    required this.mate,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final names = [for (final player in stats.players) player.name];
    String nameOf(StatPlayer player) => shortNameAmong(player.name, names);
    final own = stats.totalsOf(stats.userId);
    final other = stats.totalsOf(mate.id);
    final rows = [
      (l10n.matchTimelineGoal, own.goals, other.goals),
      (l10n.statisticsAssists, own.assists, other.assists),
      (l10n.navMatches, own.matches, other.matches),
      (l10n.uiVotes, own.votes, other.votes),
      (l10n.matchPollTitle, own.playerOfTheMatch, other.playerOfTheMatch),
      (l10n.uiYellowCards, own.yellow, other.yellow),
      (l10n.uiRedCards, own.red, other.red),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final player in mates)
                _Mate(
                  key: ValueKey('statistics-mate-${player.id}'),
                  player: player,
                  name: nameOf(player),
                  selected: player.id == mate.id,
                  onTap: () => onSelected(player),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
          child: KopaCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Row(
                    spacing: Spacing.md,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.statisticsYou,
                          style: context.text(
                            16,
                            weight: FontWeight.w800,
                            color: colors.successForeground,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          nameOf(mate),
                          textAlign: TextAlign.end,
                          style: context.text(
                            16,
                            weight: FontWeight.w800,
                            color: colors.infoForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                for (final (label, mine, theirs) in rows)
                  _DuelRow(
                    label: label,
                    own: mine,
                    other: theirs,
                    otherName: nameOf(mate),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Mate extends StatelessWidget {
  final StatPlayer player;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  const _Mate({
    super.key,
    required this.player,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)!.statisticsCompareWith(player.name),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 72,
          child: Column(
            children: [
              AnimatedContainer(
                duration: context.motion(200),
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? colors.infoForeground
                        : AppColors.transparent,
                    width: 3,
                  ),
                ),
                child: PlayerCircle.forName(
                  player.name,
                  position: player.position,
                  size: 48,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: context.text(
                  14,
                  height: 1.1,
                  weight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One number for both, with bars growing out from the middle.
class _DuelRow extends StatelessWidget {
  final String label;
  final int own;
  final int other;
  final String otherName;

  const _DuelRow({
    required this.label,
    required this.own,
    required this.other,
    required this.otherName,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final most = own > other ? own : (other > 0 ? other : 1);
    return Semantics(
      container: true,
      label: AppLocalizations.of(context)!
          .statisticsCompareRow(label, own, otherName, other),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Column(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 48,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: BigNumber('$own', size: 24),
                  ),
                ),
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.text(14, weight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: BigNumber('$other', size: 24),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              spacing: 4,
              children: [
                Expanded(
                  child: StatBar(
                    fraction: own / most,
                    color: colors.grass,
                    height: 10,
                    fromRight: true,
                  ),
                ),
                Expanded(
                  child: StatBar(
                    fraction: other / most,
                    color: colors.infoForeground,
                    height: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// "Dine kampe": what the user did in each match, as a stack of blocks.
class _OwnMatches extends StatefulWidget {
  final SeasonStats stats;

  const _OwnMatches({required this.stats});

  @override
  State<_OwnMatches> createState() => _OwnMatchesState();
}

class _OwnMatchesState extends State<_OwnMatches> {
  /// The chosen match; the latest until one is tapped.
  int? _eventId;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final matches = widget.stats.matches;
    final found = matches.indexWhere((match) => match.eventId == _eventId);
    final selected = found < 0 ? matches.length - 1 : found;
    final match = matches[selected];
    final opponent = match.opponent ?? l10n.inFormUnknownOpponent;

    return KopaCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _Legend(l10n.statisticsLegendPlayed, color: colors.sunset),
              _Legend(l10n.matchTimelineGoal, color: colors.infoForeground),
              _Legend(l10n.statisticsLegendAssist, color: colors.grass),
              _Legend(l10n.matchPollTitle, color: colors.cardYellow),
              _Legend(l10n.statisticsLegendAbsent),
            ],
          ),
          const SizedBox(height: 12),
          MatchColumns(
            count: matches.length,
            selected: selected,
            onSelected: (i) => setState(() => _eventId = matches[i].eventId),
            height: 124,
            selectedColor: colors.background,
            labelOf: (i) =>
                '${matches[i].opponent ?? l10n.inFormUnknownOpponent}, '
                '${statDate(matches[i].date)}, ${_did(l10n, matches[i])}',
            builder: (context, i, width, appear) =>
                _column(context, matches[i], width, appear),
          ),
          ChosenMatch(
            title: '$opponent, ${statDate(match.date)}',
            detail: _did(l10n, match),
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
  ) {
    final colors = context.colors;
    final own = match.player(widget.stats.userId ?? -1);
    const height = 24.0;

    Widget block(Color color, Color text, [int? value]) => ColumnBlock(
          width: width,
          height: height,
          appear: appear,
          color: color,
          textColor: text,
          value: value,
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: 4,
        children: own == null
            ? [
                ColumnBlock.absent(
                  width: width,
                  height: height,
                  appear: appear,
                ),
              ]
            : [
                if (own.playerOfTheMatch) block(colors.cardYellow, colors.dirt),
                if (own.assists > 0)
                  block(colors.grass, colors.white, own.assists),
                if (own.goals > 0)
                  block(colors.infoForeground, colors.white, own.goals),
                block(colors.sunset, colors.dirt),
              ],
      ),
    );
  }

  /// "1 mål, 2 assists, kampens spiller"
  String _did(AppLocalizations l10n, MatchLogEntry match) {
    final own = match.player(widget.stats.userId ?? -1);
    if (own == null) return l10n.statisticsYouWereAbsent;
    final parts = [
      if (own.goals > 0) l10n.statisticsGoalCount(own.goals),
      if (own.assists > 0) l10n.statisticsAssistCount(own.assists),
      if (own.playerOfTheMatch) l10n.statisticsWasPlayerOfTheMatch,
    ];
    return parts.isEmpty ? l10n.statisticsYouPlayed : parts.join(', ');
  }
}

class _Legend extends StatelessWidget {
  final String label;

  /// Null for the dashed "not there".
  final Color? color;

  const _Legend(this.label, {this.color});

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        SizedBox(
          width: 18,
          height: 14,
          child: color == null
              ? CustomPaint(
                  painter: DashedBoxPainter(context.colors.grey5, radius: 4),
                )
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
        ),
        Flexible(
          child: Text(
            label,
            style: context.text(14, weight: FontWeight.w600, height: 1.2),
          ),
        ),
      ],
    );
  }
}
