import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/football_pitch.dart';
import 'package:kopa/component/match/player_formation.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// The line-up on a white pitch, with the own goal at the bottom. Places
/// nobody has yet are dashed.
class PlayerPositionsCard extends StatelessWidget {
  final PlayerFormation formation;

  /// One entry per place in [formation]; null where nobody stands.
  final List<MatchPlayer?> starters;
  final List<MatchPlayer> bench;

  /// In the middle of an empty pitch, e.g. "Venter på holdet". The players
  /// are left out when it is set.
  final String? emptyText;

  /// Under [emptyText], e.g. a button.
  final Widget? emptyAction;

  const PlayerPositionsCard({
    super.key,
    required this.formation,
    required this.starters,
    this.bench = const [],
    this.emptyText,
    this.emptyAction,
  });

  /// Room for every line of players, also when their names are larger.
  static double heightFor(BuildContext context, PlayerFormation formation) {
    final lines = '-'.allMatches(formation.label).length + 1;
    final extraText = MediaQuery.textScalerOf(context).scale(14) - 14;
    return 420 + math.max(0, lines - 3) * 80 + (lines + 1) * extraText;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final emptyText = this.emptyText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        SizedBox(
          height: heightFor(context, formation),
          child: WhitePitch(
            child: emptyText == null
                ? Stack(
                    children: [
                      for (final (index, slot) in formation.slots.indexed)
                        PitchPlace(
                          slot: slot,
                          child: PitchPlayer(
                            slot: slot,
                            player: index < starters.length
                                ? starters[index]
                                : null,
                          ),
                        ),
                    ],
                  )
                : Center(
                    child: ColoredBox(
                      color: colors.surface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 12,
                          children: [
                            Text(
                              emptyText,
                              textAlign: TextAlign.center,
                              style: styles.bodyBold.copyWith(
                                fontSize: 16,
                                letterSpacing: 0,
                                fontWeight: FontWeight.w700,
                                color: colors.dirt,
                              ),
                            ),
                            if (emptyAction case final action?) action,
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        if (emptyText == null && bench.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.matchLineupBench(
                bench.map((player) => firstNameOf(player.name)).join(', '),
              ),
              style: styles.body3.copyWith(
                fontSize: 14,
                color: colors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

/// Puts [child] with its middle where [slot] is on the pitch.
class PitchPlace extends StatelessWidget {
  final FormationSlot slot;
  final Widget child;

  const PitchPlace({super.key, required this.slot, required this.child});

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: CustomSingleChildLayout(
          delegate: _PlaceDelegate(Offset(slot.x, slot.y), slot.maxWidth),
          child: child,
        ),
      );
}

class _PlaceDelegate extends SingleChildLayoutDelegate {
  final Offset place;

  /// Of the pitch's width.
  final double maxWidth;

  const _PlaceDelegate(this.place, this.maxWidth);

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: constraints.maxWidth * maxWidth,
        maxHeight: constraints.maxHeight,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
        (size.width * place.dx - childSize.width / 2)
            .clamp(0, size.width - childSize.width),
        (size.height * place.dy - childSize.height / 2)
            .clamp(0, size.height - childSize.height),
      );

  @override
  bool shouldRelayout(_PlaceDelegate old) =>
      old.place != place || old.maxWidth != maxWidth;
}

/// A player on the pitch with their first name, or the empty place.
class PitchPlayer extends StatelessWidget {
  final FormationSlot slot;
  final MatchPlayer? player;

  /// A player is being dragged over it.
  final bool highlighted;

  const PitchPlayer({
    super.key,
    required this.slot,
    required this.player,
    this.highlighted = false,
  });

  static const double width = 76;
  static const double circleSize = 56;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final player = this.player;

    return Semantics(
      label: player == null
          ? slot.fallbackName
          : '${slot.fallbackName}: ${player.name}',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: highlighted ? colors.tintGreen : colors.surface,
              ),
              child: player == null
                  ? PlayerCircle.missing(
                      initials: slot.fallbackLabel,
                      size: circleSize,
                    )
                  : PlayerCircle.forName(
                      player.name,
                      position: player.position,
                      size: circleSize,
                      borderColor: highlighted ? colors.dirt : null,
                      borderWidth: 2.5,
                    ),
            ),
            if (player != null)
              Text(
                firstNameOf(player.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: styles.bodyBold.copyWith(
                  fontSize: 14,
                  height: 1.1,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w700,
                  color: colors.dirt,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
