import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The two teams' badges with their names, and VS or the score between.
class MatchFaceOff extends StatelessWidget {
  final MatchDetails match;
  final TeamDetails? ownTeam;
  final double badgeSize;

  /// Between the badges; "VS" when null.
  final Widget? center;

  const MatchFaceOff({
    super.key,
    required this.match,
    this.ownTeam,
    this.badgeSize = 70,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final ownIsHome = match.isOwnTeamHome(ownTeam?.title);
    final vsSize = badgeSize * .435;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _side(
            colors,
            styles,
            match.homeTeam ?? '?',
            ownIsHome ? ownTeam?.logoDesign : null,
            isHome: true,
          ),
        ),
        SizedBox(
          height: badgeSize,
          child: Center(
            child: center ??
                Text(
                  'VS',
                  style: styles.h2.copyWith(
                    fontSize: vsSize,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.035 * vsSize,
                    color: colors.dirt,
                  ),
                ),
          ),
        ),
        Expanded(
          child: _side(
            colors,
            styles,
            match.awayTeam ?? '?',
            ownIsHome ? null : ownTeam?.logoDesign,
            isHome: false,
          ),
        ),
      ],
    );
  }

  Widget _side(
    AppColors colors,
    AppTextStyles styles,
    String name,
    TeamLogoDesign? logo, {
    required bool isHome,
  }) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          MatchBadgeHero(
            matchId: match.id,
            isHome: isHome,
            child: MatchTeamBadge(name: name, logo: logo, size: badgeSize),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: styles.bodyBold.copyWith(
                fontSize: 16,
                height: 1.2,
                letterSpacing: -.3,
                fontWeight: FontWeight.w800,
                color: colors.dirt,
              ),
            ),
          ),
        ],
      );
}

/// Lets a team's badge fly between the card on Home and the match's own page.
class MatchBadgeHero extends StatelessWidget {
  final int matchId;
  final bool isHome;
  final Widget child;

  const MatchBadgeHero({
    super.key,
    required this.matchId,
    required this.isHome,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Hero(
        tag: ('match-badge', matchId, isHome),
        // Also when swiping back on iPhone.
        transitionOnUserGestures: true,
        createRectTween: (begin, end) => RectTween(begin: begin, end: end),
        // The whole badge grows and shrinks, letters and ring included.
        flightShuttleBuilder: (_, __, ___, ____, toHero) => MediaQuery(
          data: MediaQuery.of(toHero),
          child: Material(
            type: MaterialType.transparency,
            child: FittedBox(child: (toHero.widget as Hero).child),
          ),
        ),
        child: child,
      );
}

/// A team's logo on a white ring.
class MatchTeamBadge extends StatelessWidget {
  final String name;
  final TeamLogoDesign? logo;
  final double size;

  const MatchTeamBadge({
    super.key,
    required this.name,
    required this.logo,
    this.size = 92,
  });

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: AppColors.of(context).surface,
            shape: TeamLogoShapeBorder(logo?.shape ?? TeamLogoShape.circle),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: TeamAvatar(
              teamName: name,
              teamId: stableTeamSeed(name),
              logoDesign: logo,
              radius: size / 2 - 3,
            ),
          ),
        ),
      );
}
