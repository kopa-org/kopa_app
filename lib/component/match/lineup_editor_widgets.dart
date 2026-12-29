import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/card/player_positions_card.dart';
import 'package:kopa/component/football_pitch.dart';
import 'package:kopa/component/match/player_formation.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A player in the line-up editor. Only [selected] players are saved.
class LineupPlayer {
  final MatchPlayer player;
  final int? lineupSlot;
  final bool selected;

  const LineupPlayer({
    required this.player,
    required this.lineupSlot,
    required this.selected,
  });

  factory LineupPlayer.fromAttendance(
    EventAttendanceDetails attendance, {
    bool isInMatch = false,
  }) {
    return LineupPlayer(
      player: MatchPlayer.user(attendance.userDetails),
      lineupSlot: attendance.lineupSlot,
      selected: isInMatch || attendance.isSelected == true,
    );
  }

  factory LineupPlayer.fromExternal(ExternalPlayerDetails player) {
    return LineupPlayer(
      player: MatchPlayer.external(player),
      lineupSlot: player.lineupSlot,
      selected: true,
    );
  }

  LineupPlayer copyWith({bool? selected}) {
    return LineupPlayer(
      player: player,
      lineupSlot: lineupSlot,
      selected: selected ?? this.selected,
    );
  }
}

class LineupDragData {
  final LineupPlayer player;
  final int? fromSlot;

  const LineupDragData({
    required this.player,
    this.fromSlot,
  });
}

/// The pitch a line-up is put together on. Every place takes a dragged
/// player; a tap picks one from the bench.
class LineupEditorPitch extends StatelessWidget {
  final PlayerFormation formation;
  final List<LineupPlayer?> starters;
  final ValueChanged<LineupPlayer> onDragStarted;
  final VoidCallback onDragEnd;
  final void Function(LineupDragData data, int slot) onAccept;
  final ValueChanged<int> onTap;

  const LineupEditorPitch({
    super.key,
    required this.formation,
    required this.starters,
    required this.onDragStarted,
    required this.onDragEnd,
    required this.onAccept,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => SizedBox(
        height: PlayerPositionsCard.heightFor(context, formation),
        child: WhitePitch(
          child: Stack(
            children: [
              for (final (index, slot) in formation.slots.indexed)
                PitchPlace(
                  slot: slot,
                  child: DragTarget<LineupDragData>(
                    key: ValueKey('lineup-slot-$index'),
                    onAcceptWithDetails: (details) =>
                        onAccept(details.data, index),
                    builder: (context, candidates, _) => _place(
                      index,
                      slot,
                      isTarget: candidates.isNotEmpty,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _place(int index, FormationSlot slot, {required bool isTarget}) {
    final starter = index < starters.length ? starters[index] : null;
    final player = PitchPlayer(
      slot: slot,
      player: starter?.player,
      highlighted: isTarget,
    );
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(index),
        child: starter == null
            ? player
            : _DraggablePlayer(
                data: LineupDragData(player: starter, fromSlot: index),
                onDragStarted: onDragStarted,
                onDragEnd: onDragEnd,
                child: player,
              ),
      ),
    );
  }
}

/// The players without a place, who can be dragged to the pitch; a starter
/// dropped here is taken off it.
class LineupEditorBench extends StatelessWidget {
  final List<LineupPlayer> players;
  final ValueChanged<LineupPlayer> onDragStarted;
  final VoidCallback onDragEnd;
  final ValueChanged<LineupDragData> onAccept;

  const LineupEditorBench({
    super.key,
    required this.players,
    required this.onDragStarted,
    required this.onDragEnd,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return DragTarget<LineupDragData>(
      key: const ValueKey('lineup-bench-drop-target'),
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidates, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: l10n.uiBenchPlayers(
              players.where((player) => player.selected).length,
            ),
          ),
          KopaCard(
            borderRadius: 20,
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
            color: candidates.isEmpty ? colors.surface : colors.tintGreen,
            child: players.isEmpty
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                    child: Text(
                      l10n.uiNoPlayersOnTheBench,
                      style: styles.body.copyWith(color: colors.textSecondary),
                    ),
                  )
                : Wrap(
                    runSpacing: 12,
                    children: [
                      for (final player in players)
                        _DraggablePlayer(
                          data: LineupDragData(player: player),
                          onDragStarted: onDragStarted,
                          onDragEnd: onDragEnd,
                          child: _BenchPlayer(player: player),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _BenchPlayer extends StatelessWidget {
  final LineupPlayer player;

  const _BenchPlayer({required this.player});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final name = player.player.name;

    return Semantics(
      label: player.selected ? name : '$name, ${l10n.matchAnswerNotSelected}',
      excludeSemantics: true,
      child: SizedBox(
        width: 80,
        child: Column(
          spacing: 6,
          children: [
            // Not on the team yet; a place on the pitch picks them.
            player.selected
                ? PlayerCircle.forName(
                    name,
                    position: player.player.position,
                    size: 52,
                  )
                : PlayerCircle.missing(
                    initials: AppAvatar.initialsOf(name),
                    size: 52,
                  ),
            Text(
              firstNameOf(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.body.copyWith(
                fontSize: 14,
                height: 1.1,
                letterSpacing: 0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggablePlayer extends StatelessWidget {
  final LineupDragData data;
  final ValueChanged<LineupPlayer> onDragStarted;
  final VoidCallback onDragEnd;
  final Widget child;

  const _DraggablePlayer({
    required this.data,
    required this.onDragStarted,
    required this.onDragEnd,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => LongPressDraggable<LineupDragData>(
        data: data,
        feedback: Material(
          color: AppColors.transparent,
          child: Transform.scale(scale: 1.08, child: child),
        ),
        childWhenDragging: Opacity(opacity: .25, child: child),
        onDragStarted: () => onDragStarted(data.player),
        onDragEnd: (_) => onDragEnd(),
        onDraggableCanceled: (_, __) => onDragEnd(),
        child: child,
      );
}

/// A line of help under the pitch.
class LineupEditorNote extends StatelessWidget {
  final String text;

  /// A player is being moved right now.
  final bool isActive;

  const LineupEditorNote({
    super.key,
    required this.text,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isActive ? colors.dirt : AppColors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: styles.body3.copyWith(
          fontSize: 14,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          color: isActive ? colors.white : colors.textSecondary,
        ),
      ),
    );
  }
}
