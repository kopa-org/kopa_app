import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// One line under the team: "Afbud" and the players it is about, as small
/// circles. Initials are not names, so a tap lists them in full.
class MatchTeamRow extends StatelessWidget {
  final String label;
  final List<MatchPlayer> players;

  /// Dashed circles, for players who have not answered.
  final bool isMissing;

  /// The signed-in player, who is "Dig" in the list and "?" when missing.
  final int myId;

  /// At the end, e.g. "Skub".
  final Widget? action;

  const MatchTeamRow({
    super.key,
    required this.label,
    required this.players,
    required this.myId,
    this.isMissing = false,
    this.action,
  });

  static const double _size = 36;
  static const double _gap = 4;

  Future<void> _showNames(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        backgroundColor: AppColors.of(context).surface,
        builder: (_) => _NamesSheet(row: this),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.matchTeamRowNames(
                label,
                players.map((player) => player.name).join(', '),
              ),
              onTap: () => _showNames(context),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _showNames(context),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        // The name of the row first, but always with room
                        // for a player and "+3".
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: math.max(
                              constraints.maxWidth - 2 * _size - _gap - 8,
                              constraints.maxWidth / 2,
                            ),
                          ),
                          child: Text(
                            label,
                            style: styles.bodyBold.copyWith(
                              fontSize: 16,
                              height: 1.2,
                              letterSpacing: 0,
                              fontWeight: FontWeight.w600,
                              color: colors.dirt,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) =>
                                _circles(context, constraints.maxWidth),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (action case final action?) ...[
            const SizedBox(width: 8),
            action,
          ],
        ],
      ),
    );
  }

  Widget _circles(BuildContext context, double width) {
    final fits = ((width + _gap) / (_size + _gap)).floor().clamp(1, 99);
    final shown = players.length <= fits ? players.length : fits - 1;
    final rest = players.length - shown;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      spacing: _gap,
      children: [
        for (final player in players.take(shown))
          isMissing
              ? PlayerCircle.missing(
                  initials: player.userId == myId
                      ? '?'
                      : AppAvatar.initialsOf(player.name),
                  size: _size,
                )
              : PlayerCircle.forName(
                  player.name,
                  position: player.position,
                  size: _size,
                ),
        if (rest > 0)
          Container(
            width: _size,
            height: _size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.of(context).background,
              shape: BoxShape.circle,
            ),
            child: Text(
              '+$rest',
              textScaler: TextScaler.noScaling,
              style: (Theme.of(context).extension<AppTextStyles>() ??
                      AppTextStyles.light)
                  .bodyBold
                  .copyWith(
                    fontSize: 12,
                    height: 1,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
      ],
    );
  }
}

class _NamesSheet extends StatelessWidget {
  final MatchTeamRow row;

  const _NamesSheet({required this.row});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .7,
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Semantics(
              header: true,
              child: Text(row.label, style: styles.sectionHeader),
            ),
            PlayerGrid(
              columns: 3,
              players: [
                for (final player in row.players)
                  PlayerGridItem(
                    name: player.name,
                    position: player.position,
                    label: player.userId == row.myId
                        ? l10n.matchTeamYou
                        : player.name,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
