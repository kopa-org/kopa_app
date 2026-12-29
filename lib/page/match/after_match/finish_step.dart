import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/player/hanging_shirt.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/page/match/after_match/entrance.dart';
import 'package:kopa/page/match/after_match/score_step.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The result, the player of the match on the rail, and who scored.
class FinishStep extends StatelessWidget {
  final AfterMatchState state;
  final String opponent;

  /// Null for those who do not give fines.
  final VoidCallback? onGiveFines;
  final VoidCallback onDone;

  const FinishStep({
    super.key,
    required this.state,
    required this.opponent,
    required this.onGiveFines,
    required this.onDone,
  });

  static const _sway = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final winners = state.winners;
    final names = [
      for (final player in winners) shortNameOf(player, state.scorers),
    ];
    final verdict = state.own > state.opponent
        ? l10n.afterMatchWin(opponent)
        : state.own < state.opponent
            ? l10n.afterMatchLoss(opponent)
            : l10n.afterMatchDraw(opponent);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The shirt gives way on a small phone before anything has to
              // scroll. The rest is what the other parts take up.
              final rest = state.goals.isEmpty ? 295 : 411;
              final shirtWidth =
                  ((constraints.maxHeight - rest) * PlayerShirt.aspectRatio)
                      .clamp(116.0, 224.0);
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        children: [
                          SizedBox(
                              height: constraints.maxHeight < 560 ? 8 : 24),
                          Entrance(
                            delay: const Duration(milliseconds: 100),
                            duration: const Duration(milliseconds: 500),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                verdict,
                                textAlign: TextAlign.center,
                                style: styles.subtitle1.copyWith(height: 1.3),
                              ),
                            ),
                          ),
                          Entrance(
                            delay: const Duration(milliseconds: 200),
                            duration: const Duration(milliseconds: 600),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: BigScore.result(state.home, state.away),
                            ),
                          ),
                          if (winners.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 48),
                              child: SvgPicture.asset(
                                'assets/illustrations/kopa_heart.svg',
                                height: shirtWidth * .85,
                                excludeFromSemantics: true,
                              ),
                            )
                          else ...[
                            const SizedBox(height: 26),
                            const ShirtRail(),
                            _Shirts(winners: winners, width: shirtWidth),
                            const SizedBox(height: 14),
                            Entrance(
                              delay: const Duration(milliseconds: 600),
                              duration: const Duration(milliseconds: 500),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  spacing: 2,
                                  children: [
                                    Text(
                                      l10n.afterMatchWinners(winners.length),
                                      textAlign: TextAlign.center,
                                      style: styles.body.copyWith(
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      names.length == 1
                                          ? names.single
                                          : l10n.afterMatchAnd(
                                              names
                                                  .sublist(0, names.length - 1)
                                                  .join(', '),
                                              names.last,
                                            ),
                                      textAlign: TextAlign.center,
                                      style: styles.h4
                                          .copyWith(fontWeight: FontWeight.w800)
                                          .copyWith(height: 1.15),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                        child: state.goals.isEmpty
                            ? null
                            : Entrance(
                                delay: const Duration(milliseconds: 750),
                                duration: const Duration(milliseconds: 500),
                                child: _GoalsCard(state: state),
                              ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Entrance(
          delay: const Duration(milliseconds: 850),
          duration: const Duration(milliseconds: 500),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                if (onGiveFines case final onGiveFines?)
                  Expanded(
                    child: TallAction(
                      child: Button(
                        key: const ValueKey('after-match-fines'),
                        buttonText: l10n.afterMatchGiveFines,
                        variant: ButtonVariant.secondary,
                        leading: const KopaIcon(KopaIcons.coin, size: 20),
                        onPressed: onGiveFines,
                      ),
                    ),
                  ),
                Expanded(
                  child: TallAction(
                    child: Button(
                      key: const ValueKey('after-match-done'),
                      buttonText: l10n.afterMatchDone,
                      onPressed: onDone,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Shirts extends StatelessWidget {
  final List<MatchPlayer> winners;
  final double width;

  const _Shirts({required this.winners, required this.width});

  @override
  Widget build(BuildContext context) => Semantics(
        label: [for (final player in winners) player.name].join(', '),
        excludeSemantics: true,
        // A tie: smaller shirts next to each other.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              for (final player in winners)
                HangingShirt(
                  name: player.name,
                  position: player.position,
                  width: winners.length == 1 ? width : width * .75,
                  showName: true,
                  delay: FinishStep._sway,
                ),
            ],
          ),
        ),
      );
}

/// "Mål: Ahmed 2, Peter 1" and "Assist: Peter 1, Emil 1".
class _GoalsCard extends StatelessWidget {
  final AfterMatchState state;

  const _GoalsCard({required this.state});

  /// Each player once, with how many times they are in [players]; most
  /// first.
  static List<(MatchPlayer, int)> _count(Iterable<MatchPlayer> players) {
    final counts = <int, (MatchPlayer, int)>{};
    for (final player in players) {
      counts.update(
        player.stableId,
        (entry) => (entry.$1, entry.$2 + 1),
        ifAbsent: () => (player, 1),
      );
    }
    final order = counts.values.indexed.toList()
      ..sort((a, b) {
        final byCount = b.$2.$2.compareTo(a.$2.$2);
        return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
      });
    return [for (final (_, entry) in order) entry];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final label = styles.bodyBold.copyWith(letterSpacing: 0);
    final value = label.copyWith(fontWeight: FontWeight.w700);
    final scorers = _count(state.goals.map((goal) => goal.scorer));
    final assists = _count(state.goals.map((goal) => goal.assist).nonNulls);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          children: [
            Row(
              spacing: 18,
              children: [
                Text(l10n.afterMatchGoals, style: label),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      for (final (player, count) in scorers)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 8,
                          children: [
                            ExcludeSemantics(
                              child: PlayerShirt(
                                name: '',
                                position: player.position,
                                width: 32,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                '${shortNameOf(player, state.scorers)} $count',
                                style: value,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (assists.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: SizedBox(
                  height: 1,
                  width: double.infinity,
                  child: ColoredBox(color: colors.background),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 18,
                children: [
                  Text(l10n.afterMatchAssists, style: label),
                  Expanded(
                    child: Text(
                      [
                        for (final (player, count) in assists)
                          '${shortNameOf(player, state.scorers)} $count',
                      ].join(', '),
                      textAlign: TextAlign.end,
                      style: value,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
