import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/component/card/match_hero_card.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/home/home_bento_card.dart';
import 'package:kopa/component/match/player_of_match_summary_card.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

class HomeLatestResultCard extends StatelessWidget {
  final MatchDetails? match;
  final UserDetails currentUser;
  final void Function(MatchDetails match) onOpenMatch;
  final String Function(MatchDetails match, String source) matchHeroTag;

  const HomeLatestResultCard({
    super.key,
    required this.match,
    required this.currentUser,
    required this.onOpenMatch,
    required this.matchHeroTag,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final match = this.match;
    final score = match == null
        ? '--'
        : '${match.homeTeamScore ?? 0} - ${match.awayTeamScore ?? 0}';
    final result = _resultStatus(match, currentUser);
    final motm = match?.matchPollDetails?.winnerName;
    final motmVotes = match?.matchPollDetails?.playerOfTheMatchVotes;
    final events = match?.matchEventDetailsList ?? const [];
    final goalCount =
        events.where((event) => event.type == MatchEventType.goal).length;
    final yellowCardCount =
        events.where((event) => event.type == MatchEventType.yellowCard).length;
    final redCardCount =
        events.where((event) => event.type == MatchEventType.redCard).length;
    final cardHeroTag =
        match == null ? null : matchHeroTag(match, 'home_latest');
    final ownTeamName = currentUser.teamDetails?.title;
    final ownTeamLogo = currentUser.teamDetails?.logoDesign;

    return HomeBentoCard(
      padding: const EdgeInsets.fromLTRB(
          Spacing.lg, Spacing.sm, Spacing.lg, Spacing.md),
      color: appColors.white,
      child: InkWell(
        onTap: match == null ? null : () => onOpenMatch(match),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Row(
              children: [
                if (result != null) MatchResultBadge(result: result),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TeamBadgeLabel(
                  teamName: match?.homeTeam ??
                      AppLocalizations.of(context)!.matchScoreHome,
                  teamId: stableTeamSeed(match?.homeTeam ??
                      AppLocalizations.of(context)!.matchScoreHome),
                  logoDesign: ownTeamName != null &&
                          teamNamesMatch(
                            match?.homeTeam ??
                                AppLocalizations.of(context)!.matchScoreHome,
                            ownTeamName,
                          )
                      ? ownTeamLogo
                      : null,
                  heroTag: cardHeroTag == null
                      ? null
                      : MatchHeroCard.logoHeroTag(
                          cardHeroTag,
                          TeamSide.home,
                        ),
                  width: 86,
                  radius: 22,
                  labelMaxLines: 2,
                  labelStyle: appTextStyles.caption.copyWith(
                    color: appColors.dirt,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                // Centred on the badges (2 * (radius 22 + padding 5)).
                SizedBox(
                  height: 54,
                  child: Center(
                    child: Text(
                      score,
                      style: appTextStyles.h2.copyWith(
                        color: appColors.dirt,
                        fontSize: 42,
                      ),
                    ),
                  ),
                ),
                TeamBadgeLabel(
                  teamName: match?.awayTeam ??
                      AppLocalizations.of(context)!.matchScoreAway,
                  teamId: stableTeamSeed(match?.awayTeam ??
                      AppLocalizations.of(context)!.matchScoreAway),
                  logoDesign: ownTeamName != null &&
                          teamNamesMatch(
                            match?.awayTeam ??
                                AppLocalizations.of(context)!.matchScoreAway,
                            ownTeamName,
                          )
                      ? ownTeamLogo
                      : null,
                  heroTag: cardHeroTag == null
                      ? null
                      : MatchHeroCard.logoHeroTag(
                          cardHeroTag,
                          TeamSide.away,
                        ),
                  width: 86,
                  radius: 22,
                  labelMaxLines: 2,
                  labelStyle: appTextStyles.caption.copyWith(
                    color: appColors.dirt,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.lg),
            PlayerOfMatchSummaryCard(
              playerName: motm,
              voteCount: motmVotes,
            ),
            if (match != null) ...[
              const SizedBox(height: Spacing.lg),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppLocalizations.of(context)!.uiMatchHistory,
                  style: appTextStyles.label.copyWith(
                    color: appColors.grey5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: Spacing.sm),
              if (events.isEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppLocalizations.of(context)!.uiNoEventsRecorded,
                    style: appTextStyles.caption2.copyWith(
                      color: appColors.grey5,
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _LatestResultEventSummary(
                        icon: Icons.sports_soccer,
                        label: AppLocalizations.of(context)!.matchTimelineGoal,
                        count: goalCount,
                        color: appColors.primary,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: _LatestResultEventSummary(
                        icon: Icons.crop_portrait,
                        label: AppLocalizations.of(context)!.uiYellowCards,
                        count: yellowCardCount,
                        color: appColors.warning,
                      ),
                    ),
                    const SizedBox(width: Spacing.sm),
                    Expanded(
                      child: _LatestResultEventSummary(
                        icon: Icons.crop_portrait,
                        label: AppLocalizations.of(context)!.uiRedCards,
                        count: redCardCount,
                        color: appColors.error,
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

class _LatestResultEventSummary extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _LatestResultEventSummary({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.xs,
        vertical: Spacing.sm,
      ),
      decoration: BoxDecoration(
        color: appColors.white.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: Spacing.xs),
              Text(
                '$count',
                style: appTextStyles.subtitle2.copyWith(
                  color: appColors.dirt,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: appTextStyles.caption3.copyWith(
              color: appColors.grey5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

MatchResultStatus? _resultStatus(
  MatchDetails? match,
  UserDetails currentUser,
) {
  if (match == null ||
      match.homeTeamScore == null ||
      match.awayTeamScore == null) {
    return null;
  }

  final isHome = _isOwnTeamHome(match, currentUser.teamDetails?.title);
  final currentScore = isHome ? match.homeTeamScore! : match.awayTeamScore!;
  final opponentScore = isHome ? match.awayTeamScore! : match.homeTeamScore!;

  return MatchResultStatus.fromScores(
    teamScore: currentScore,
    opponentScore: opponentScore,
  );
}

/// Which side the team played on, decided as the backend's `TeamSide` does:
/// by the team's name when only one side contains it (so "Kopa IF (1)" still
/// counts as "Kopa IF"), otherwise, as in a club derby, by the stored flag.
bool _isOwnTeamHome(MatchDetails match, String? ownTeamName) {
  final ownName = _compactTeamName(ownTeamName);
  if (ownName.isNotEmpty) {
    final home = _containsTeamName(match.homeTeam, ownName);
    final away = _containsTeamName(match.awayTeam, ownName);
    if (home && !away) return true;
    if (away && !home) return false;
  }
  return match.isHomeTeam ?? true;
}

bool _containsTeamName(String? fixtureName, String ownName) {
  final name = _compactTeamName(fixtureName);
  return name.isNotEmpty && (name.contains(ownName) || ownName.contains(name));
}

String _compactTeamName(String? name) => (name ?? '')
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
