import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// One side of a match on one line: badge, name and goals.
class TeamRow extends StatelessWidget {
  final String name;
  final int? score;

  /// The team's own badge; other teams get one made from their name.
  final TeamLogoDesign? logoDesign;

  /// The winner, and both sides of a match not played yet, are bold.
  final bool strong;
  final double badgeSize;

  const TeamRow({
    super.key,
    required this.name,
    this.score,
    this.logoDesign,
    this.strong = true,
    this.badgeSize = 32,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final weight = strong ? FontWeight.w700 : FontWeight.w500;
    final score = this.score;

    return Row(
      children: [
        ExcludeSemantics(
          child: TeamAvatar(
            teamName: name,
            teamId: stableTeamSeed(name),
            logoDesign: logoDesign,
            radius: badgeSize / 2,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: styles.bodyBold.copyWith(
              fontSize: 17,
              height: 1.2,
              letterSpacing: 0,
              fontWeight: weight,
              color: colors.dirt,
            ),
          ),
        ),
        if (score != null)
          Text(
            '$score',
            style: styles.h2.copyWith(
              fontSize: 24,
              height: 1,
              letterSpacing: 0,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: colors.dirt,
            ),
          ),
      ],
    );
  }
}

/// Both sides of a match, home side first, with goals once it is played.
class TeamRows extends StatelessWidget {
  final MatchDetails match;
  final TeamDetails? ownTeam;
  final double badgeSize;

  /// False leaves the goals out even when there are some.
  final bool showScore;

  const TeamRows({
    super.key,
    required this.match,
    this.ownTeam,
    this.badgeSize = 32,
    this.showScore = true,
  });

  @override
  Widget build(BuildContext context) {
    final home = match.homeTeamScore;
    final away = match.awayTeamScore;
    final played = showScore && home != null && away != null;
    final ownIsHome = match.isOwnTeamHome(ownTeam?.title);

    return Column(
      spacing: 10,
      children: [
        TeamRow(
          name: match.homeTeam ?? '?',
          score: played ? home : null,
          strong: !played || home >= away,
          logoDesign: ownIsHome ? ownTeam?.logoDesign : null,
          badgeSize: badgeSize,
        ),
        TeamRow(
          name: match.awayTeam ?? '?',
          score: played ? away : null,
          strong: !played || away >= home,
          logoDesign: ownIsHome ? null : ownTeam?.logoDesign,
          badgeSize: badgeSize,
        ),
      ],
    );
  }
}
