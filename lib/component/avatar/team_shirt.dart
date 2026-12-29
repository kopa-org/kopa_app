import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The front of a white shirt with the team's badge on the chest.
class TeamShirt extends StatelessWidget {
  final String teamName;

  /// Gives a badge without a [design] the colours the team has elsewhere.
  final int? teamId;

  /// Null gives a badge made from the name, as elsewhere in the app.
  final TeamLogoDesign? design;
  final double width;

  const TeamShirt({
    super.key,
    required this.teamName,
    this.teamId,
    required this.design,
    this.width = 240,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final unit = width / 120;

    return SizedBox(
      width: width,
      height: width / PlayerShirt.aspectRatio,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: PlayerShirtPainter(
                shirt: colors.surface,
                text: colors.dirt,
                shade: colors.black,
                outline: colors.shirtEdge,
                dashed: false,
                front: true,
                initials: '',
                textStyle: styles.bodyBold,
              ),
            ),
          ),
          Positioned(
            left: 60 * unit,
            top: 24 * unit,
            child: TeamAvatar(
              teamName: teamName,
              teamId: teamId ?? stableTeamSeed(teamName),
              logoDesign: design,
              radius: 14 * unit,
            ),
          ),
        ],
      ),
    );
  }
}
