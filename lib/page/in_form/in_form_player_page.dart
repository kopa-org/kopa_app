import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/in_form_player_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/page/in_form/in_form_match_edit_sheet.dart';
import 'package:kopa/page/in_form/in_form_ui.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/theme/spacing.dart';

class InFormPlayerPage extends StatelessWidget {
  final int teamId;
  final InFormLeaderboardRow row;
  final InFormPeriod period;

  /// A finished season to show (period "Sæson"); null = the active season.
  final int? seasonId;

  /// Shown next to "Kampe"; defaults to the period's name.
  final String? periodLabel;

  /// Called after match data was changed, so the league table can refresh.
  final VoidCallback? onScoresChanged;

  @visibleForTesting
  final InFormPlayerLoader? loader;

  const InFormPlayerPage({
    super.key,
    required this.teamId,
    required this.row,
    required this.period,
    this.seasonId,
    this.periodLabel,
    this.onScoresChanged,
    this.loader,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => InFormPlayerCubit(
        teamId: teamId,
        playerId: row.userId,
        period: period,
        seasonId: seasonId,
        loader: loader,
      )..load(),
      child: _InFormPlayerView(
        row: row,
        periodLabel: periodLabel ?? period.label,
        onScoresChanged: onScoresChanged,
      ),
    );
  }
}

class _InFormPlayerView extends StatelessWidget {
  final InFormLeaderboardRow row;
  final String periodLabel;
  final VoidCallback? onScoresChanged;

  const _InFormPlayerView({
    required this.row,
    required this.periodLabel,
    required this.onScoresChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return PageScaffold(
      title: row.userName,
      showTopBar: false,
      useBottomSafeArea: false,
      body: BlocBuilder<InFormPlayerCubit, InFormPlayerState>(
        builder: (context, state) {
          final cubit = context.read<InFormPlayerCubit>();
          final breakdown = state.breakdown;

          return RefreshIndicator.adaptive(
            color: context.colors.grass,
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                Spacing.md,
                Spacing.sm,
                Spacing.md,
                Spacing.lg + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                const StatSubpageHeader(),
                const SizedBox(height: Spacing.md),
                _PlayerHero(row: row, total: breakdown?.total ?? row.total),
                const SizedBox(height: Spacing.itemGap),
                _PlayerMetrics(row: row),
                const SizedBox(height: Spacing.lg),
                _MatchesHeading(period: periodLabel),
                const SizedBox(height: Spacing.itemGap),
                if (breakdown == null)
                  state.status == InFormPlayerStatus.failure
                      ? ErrorMessage(
                          message: l10n.uiCouldNotFetchPointDetails,
                          onRetry: cubit.load,
                        )
                      : const LoadingIndicator()
                else if (breakdown.matches.isEmpty && breakdown.bonuses.isEmpty)
                  KopaCard(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: Text(
                      l10n.uiNoPointsInTheSelectedPeriod,
                      textAlign: TextAlign.center,
                      style: context.text(16, height: 1.4),
                    ),
                  )
                else ...[
                  for (final match in breakdown.matches)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Spacing.itemGap),
                      child: _MatchCard(
                        match: match,
                        expanded:
                            state.expandedEventIds.contains(match.eventId),
                        canEditPosition: breakdown.canEditPosition,
                        canEditMatchData: breakdown.canEditMatchData,
                        onToggle: () => cubit.toggleMatch(match.eventId),
                        onEdit: () => _editMatch(
                          context,
                          match,
                          breakdown.canEditMatchData,
                        ),
                      ),
                    ),
                  if (breakdown.bonuses.isNotEmpty)
                    _Bonuses(entries: breakdown.bonuses),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _editMatch(
    BuildContext context,
    InFormMatchBreakdown match,
    bool canEditMatchData,
  ) async {
    final cubit = context.read<InFormPlayerCubit>();
    final messenger = AppMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;

    final changes = await showInFormMatchEditSheet(
      context,
      match: match,
      canEditMatchData: canEditMatchData,
    );
    if (changes == null || changes.isEmpty) return;

    final saved = await cubit.updateMatch(match.eventId, changes);
    messenger.show(saved ? l10n.inFormSaved : l10n.inFormSaveFailed);
    if (saved) onScoresChanged?.call();
  }
}

/// "Kampe", with the period the points are from at the end.
class _MatchesHeading extends StatelessWidget {
  final String period;

  const _MatchesHeading({required this.period});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: Spacing.sm,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  AppLocalizations.of(context)!.inFormMatches,
                  style: context.styles.sectionHeader,
                ),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * .55,
              ),
              child: Text(
                period,
                textAlign: TextAlign.end,
                style: context.text(14, weight: FontWeight.w600, height: 1.2),
              ),
            ),
          ],
        ),
      );
}

class _PlayerHero extends StatelessWidget {
  final InFormLeaderboardRow row;
  final double total;

  const _PlayerHero({required this.row, required this.total});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final roomForHand = MediaQuery.textScalerOf(context).scale(1) < 1.3;

    return KopaCard(
      borderRadius: 20,
      padding: EdgeInsets.zero,
      color: colors.lightGrass,
      clip: true,
      child: Stack(
        children: [
          if (roomForHand)
            Positioned(
              right: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: SvgPicture.asset(
                  'assets/illustrations/kopa_thumb.svg',
                  height: 128,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  spacing: Spacing.itemGap,
                  children: [
                    ExcludeSemantics(
                      child: PlayerCircle.forName(
                        row.userName,
                        position: row.position,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              row.userName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.text(
                                24,
                                weight: FontWeight.w800,
                                height: 1.15,
                                spacing: -.72,
                              ),
                            ),
                          ),
                          if (row.position != null)
                            Text(
                              inFormPositionLabel(row.position),
                              style: context.text(14, height: 1.4),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: EdgeInsets.only(right: roomForHand ? 112 : 0),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BigNumber(inFormNumber(total), size: 64),
                        const SizedBox(height: 8),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 6,
                          children: [
                            Text(
                              l10n.uiPointsLabel,
                              style: context.text(16, weight: FontWeight.w600),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                l10n.statisticsOnTheTeam(
                                  l10n.statisticsRank(row.rank),
                                ),
                                style: context.text(
                                  14,
                                  weight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerMetrics extends StatelessWidget {
  final InFormLeaderboardRow row;

  const _PlayerMetrics({required this.row});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;
    final leads = row.rank == 1;

    Widget tile(int delay, Color color, String value, String label) => Expanded(
          child: RiseIn(
            delay: delay,
            child: MergeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BigNumber(value, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      style: context.text(14, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.sm,
        children: [
          tile(
            60,
            colors.tintGreen,
            inFormSigned(row.latestRound),
            l10n.inFormLatest,
          ),
          tile(
            120,
            colors.tintBlue,
            leads ? l10n.uiLeading : inFormNumber(row.pointsToFirst),
            leads ? l10n.inFormFirstPlace : l10n.inFormUpToFirst,
          ),
          tile(
            180,
            colors.tintOrange,
            statSigned(row.rankChange),
            l10n.uiMovement,
          ),
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  final InFormMatchBreakdown match;
  final bool expanded;
  final bool canEditPosition;
  final bool canEditMatchData;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const _MatchCard({
    required this.match,
    required this.expanded,
    required this.canEditPosition,
    required this.canEditMatchData,
    required this.onToggle,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context)!;

    final venue = match.isHomeTeam ? l10n.inFormHome : l10n.inFormAway;
    final date = match.date;

    return KopaCard(
      padding: EdgeInsets.zero,
      clip: true,
      child: Column(
        children: [
          MergeSemantics(
            child: Semantics(
              button: true,
              expanded: expanded,
              child: InkWell(
                onTap: onToggle,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              date == null
                                  ? venue
                                  : '${statDate(date)} · $venue',
                              style: context.text(
                                14,
                                color: colors.textSecondary,
                              ),
                            ),
                            Row(
                              spacing: 8,
                              children: [
                                Flexible(
                                  child: Text(
                                    match.opponent ??
                                        l10n.inFormUnknownOpponent,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.text(
                                      16,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (match.result != null)
                                  _ScoreBadge(match: match),
                              ],
                            ),
                            // Only when it is not the usual position.
                            if (match.override.position != null)
                              Text(
                                '${l10n.inFormPlayedAs(
                                  inFormPositionLabel(match.position),
                                )} (${l10n.inFormPositionChanged})',
                                style: context.text(
                                  14,
                                  color: colors.infoForeground,
                                ),
                              ),
                          ],
                        ),
                      ),
                      InFormPointsPill(match.total),
                      AnimatedRotation(
                        turns: expanded ? .5 : 0,
                        duration: context.motion(200),
                        child: const KopaIcon(KopaIcons.chevronDown, size: 18),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: context.motion(200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? _MatchDetails(
                    match: match,
                    editLabel: canEditMatchData
                        ? l10n.inFormEditMatch
                        : l10n.inFormChangePosition,
                    onEdit: canEditPosition || canEditMatchData ? onEdit : null,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// "3–1" on the result's colour.
class _ScoreBadge extends StatelessWidget {
  final InFormMatchBreakdown match;

  const _ScoreBadge({required this.match});

  @override
  Widget build(BuildContext context) {
    final result = MatchResultStatus.fromScores(
      teamScore: match.teamGoals ?? 0,
      opponentScore: match.opponentGoals ?? 0,
    );
    final (background, foreground) = result.colors(context.colors);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '${match.teamGoals}–${match.opponentGoals}',
        style: context.text(
          14,
          weight: FontWeight.w800,
          height: 1,
          color: foreground,
        ),
      ),
    );
  }
}

/// Every point of one match, by category.
class _MatchDetails extends StatelessWidget {
  final InFormMatchBreakdown match;
  final String editLabel;

  /// Null for a player who may not change anything here.
  final VoidCallback? onEdit;

  const _MatchDetails({
    required this.match,
    required this.editLabel,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final onEdit = this.onEdit;
    final byCategory = <String, List<InFormScoreEntry>>{};
    for (final entry in match.entries) {
      byCategory.putIfAbsent(entry.category, () => []).add(entry);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final category in inFormCategories)
          if (byCategory[category] case final entries?) ...[
            InFormCategoryHeading(category),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InFormScoreLine(
                  label: entry.description,
                  value: entry.value,
                ),
              ),
          ],
        if (onEdit != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                backgroundColor: context.colors.background,
                foregroundColor: context.colors.dirt,
                minimumSize: const Size(48, 48),
                shape: const StadiumBorder(),
                textStyle: context.text(16, weight: FontWeight.w600),
              ),
              child: Text(editLabel),
            ),
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Points that do not belong to a match: streaks and monthly prizes.
class _Bonuses extends StatelessWidget {
  final List<InFormScoreEntry> entries;

  const _Bonuses({required this.entries});

  @override
  Widget build(BuildContext context) => KopaCard(
        padding: const EdgeInsets.only(bottom: 6),
        clip: true,
        child: Column(
          children: [
            const InFormCategoryHeading('bonus'),
            for (final entry in entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: InFormScoreLine(
                  label: entry.description,
                  caption: statDate(entry.awardedOn),
                  value: entry.value,
                ),
              ),
          ],
        ),
      );
}
