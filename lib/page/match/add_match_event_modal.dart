import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

typedef SaveMatchEvents = Future<List<int>> Function(
    List<CreateMatchEventCommand> commands);

/// Adds match events from one screen: the type on top (a goal unless told
/// otherwise), the players below, the minute and the save buttons at the
/// bottom. A goal is two taps: the scorer, then save.
///
/// [matchDayPlayerIds] are the [MatchPlayer.stableId]s of the players in the
/// match; they are listed first, ahead of the rest of the squad.
Future<void> showAddMatchEventModal(
  BuildContext context,
  int matchId,
  List<MatchPlayer> players,
  UserDetails currentUserData,
  Future<void> Function() onSaved, {
  Set<int> matchDayPlayerIds = const {},
  String? opponentName,
  SaveMatchEvents saveEvents = MatchRepository.createMatchEvents,
}) async {
  await showCupertinoModalBottomSheet(
    context: context,
    expand: true,
    // The player list scrolls, so a downward drag must not close the sheet.
    enableDrag: false,
    builder: (modalContext) => _AddMatchEventScreen(
      matchId: matchId,
      players: players,
      matchDayPlayerIds: matchDayPlayerIds,
      opponentName: opponentName,
      currentUserData: currentUserData,
      onSaved: onSaved,
      saveEvents: saveEvents,
    ),
  );
}

class _AddMatchEventScreen extends StatefulWidget {
  final int matchId;
  final List<MatchPlayer> players;
  final Set<int> matchDayPlayerIds;
  final String? opponentName;
  final UserDetails currentUserData;
  final Future<void> Function() onSaved;
  final SaveMatchEvents saveEvents;

  const _AddMatchEventScreen({
    required this.matchId,
    required this.players,
    required this.matchDayPlayerIds,
    required this.opponentName,
    required this.currentUserData,
    required this.onSaved,
    required this.saveEvents,
  });

  @override
  State<_AddMatchEventScreen> createState() => _AddMatchEventScreenState();
}

class _AddMatchEventScreenState extends State<_AddMatchEventScreen> {
  static const _types = [
    MatchEventType.goal,
    MatchEventType.opponentGoal,
    MatchEventType.yellowCard,
    MatchEventType.redCard,
    MatchEventType.substitution,
    MatchEventType.penaltyKick,
  ];

  /// Extra time included; anything above is a typo.
  static const _maxMinute = 130;

  final _minuteController = TextEditingController();
  MatchEventType _type = MatchEventType.goal;
  MatchPlayer? _primary;
  MatchPlayer? _secondary;

  /// Whether the player list fills the second slot (assist or player off).
  bool _fillingSecondary = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _minuteController.dispose();
    super.dispose();
  }

  bool get _canSave {
    if (_isSaving) return false;
    if (!_type.hasPlayer) return true;
    if (_primary == null) return false;
    return !_type.requiresSecondPlayer || _secondary != null;
  }

  int? get _minute {
    final minute = int.tryParse(_minuteController.text.trim());
    if (minute == null) return null;
    return minute.clamp(0, _maxMinute);
  }

  void _selectType(MatchEventType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      // An assist and a player going off are not the same thing.
      _secondary = null;
      _fillingSecondary = type.hasSecondPlayer && _primary != null;
    });
  }

  void _selectPlayer(MatchPlayer player) {
    setState(() {
      if (_fillingSecondary) {
        _secondary = player;
      } else {
        _primary = player;
        // Straight on to the assist or the player going off.
        _fillingSecondary = _type.hasSecondPlayer;
      }
    });
  }

  void _clearSlot({required bool secondary}) {
    setState(() {
      if (secondary) {
        _secondary = null;
      } else {
        _primary = null;
      }
      _fillingSecondary = secondary && _primary != null;
    });
  }

  Future<void> _save({required bool addAnother}) async {
    if (!_canSave) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final command = CreateMatchEventCommand(
        eventId: widget.matchId,
        type: _type,
        minute: _minute,
        teamId: widget.currentUserData.teamDetails!.id,
        goalscorerUserId: _type.hasPlayer ? _primary?.userId : null,
        goalscorerExternalPlayerId:
            _type.hasPlayer ? _primary?.externalPlayerId : null,
        assistMakerUserId: _type.hasSecondPlayer ? _secondary?.userId : null,
        assistMakerExternalPlayerId:
            _type.hasSecondPlayer ? _secondary?.externalPlayerId : null,
      );
      await widget.saveEvents([command]);
      AppAnalytics.logEvent(
        'match_event_added',
        parameters: {'event_type': command.type.name},
      );
      // The event is saved, so the page behind can catch up on its own.
      unawaited(widget.onSaved().catchError((Object error, StackTrace stack) {
        CrashReporting.logWebError(error, stack);
      }));
      if (!mounted) return;

      if (!addAnother) {
        Navigator.of(context).pop();
        return;
      }
      messenger.show(l10n.matchEventSaved, tone: AppMessageTone.success);
      setState(() {
        _isSaving = false;
        _primary = null;
        _secondary = null;
        _fillingSecondary = false;
        _minuteController.clear();
      });
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.show(l10n.matchEventSaveFailed);
    }
  }

  String _typeLabel(AppLocalizations l10n, MatchEventType type) =>
      switch (type) {
        MatchEventType.goal => l10n.matchTimelineGoal,
        MatchEventType.opponentGoal => l10n.matchEventOpponentGoal,
        MatchEventType.yellowCard => l10n.matchEventYellowCard,
        MatchEventType.redCard => l10n.matchEventRedCard,
        MatchEventType.substitution => l10n.matchTimelineSubstitution,
        MatchEventType.penaltyKick => l10n.matchEventPenalty,
      };

  /// The same icons as the timeline, so a type looks the same when it is
  /// picked and when it is read.
  (IconData, Color) _typeIcon(AppColors colors, MatchEventType type) =>
      switch (type) {
        MatchEventType.goal => (Icons.sports_soccer, colors.primary),
        MatchEventType.opponentGoal => (Icons.sports_soccer, colors.grey4),
        MatchEventType.yellowCard => (Icons.square, colors.sun),
        MatchEventType.redCard => (Icons.square, colors.error),
        MatchEventType.substitution => (Icons.swap_horiz, colors.primary),
        MatchEventType.penaltyKick => (Icons.sports_soccer, colors.sunset),
      };

  String _primaryLabel(AppLocalizations l10n) => switch (_type) {
        MatchEventType.goal => l10n.matchEventScorer,
        MatchEventType.substitution => l10n.matchEventPlayerIn,
        MatchEventType.penaltyKick => l10n.matchEventShooter,
        _ => l10n.matchEventPlayer,
      };

  String _secondaryLabel(AppLocalizations l10n) =>
      _type == MatchEventType.substitution
          ? l10n.matchEventPlayerOut
          : l10n.matchEventAssist;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    key: const ValueKey('match-event-close'),
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(CupertinoIcons.xmark, color: colors.dirt),
                  ),
                  Expanded(
                    child: Text(
                      l10n.matchEventAddTitle,
                      textAlign: TextAlign.center,
                      style: styles.sectionHeader,
                    ),
                  ),
                  // Balances the close button so the title stays centred.
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                    Spacing.md, Spacing.sm, Spacing.md, Spacing.lg),
                children: [
                  Wrap(
                    spacing: Spacing.sm,
                    runSpacing: Spacing.sm,
                    children: [
                      for (final type in _types)
                        _TypeChip(
                          key: ValueKey('match-event-type-${type.name}'),
                          label: _typeLabel(l10n, type),
                          icon: _typeIcon(colors, type),
                          selected: type == _type,
                          onTap: _isSaving ? null : () => _selectType(type),
                        ),
                    ],
                  ),
                  const SizedBox(height: Spacing.md),
                  if (!_type.hasPlayer)
                    _OpponentGoalNote(opponentName: widget.opponentName)
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _PlayerSlot(
                            key: const ValueKey('match-event-slot-primary'),
                            label: _primaryLabel(l10n),
                            player: _primary,
                            active: !_fillingSecondary,
                            onTap: () =>
                                setState(() => _fillingSecondary = false),
                            onClear: () => _clearSlot(secondary: false),
                          ),
                        ),
                        if (_type.hasSecondPlayer) ...[
                          const SizedBox(width: Spacing.sm),
                          Expanded(
                            child: _PlayerSlot(
                              key: const ValueKey('match-event-slot-secondary'),
                              label: _secondaryLabel(l10n),
                              player: _secondary,
                              active: _fillingSecondary,
                              // The second player follows the first.
                              onTap: _primary == null
                                  ? null
                                  : () =>
                                      setState(() => _fillingSecondary = true),
                              onClear: () => _clearSlot(secondary: true),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: Spacing.md),
                    ..._buildPlayerGroups(l10n, colors, styles),
                  ],
                ],
              ),
            ),
            _buildBottomBar(l10n, colors, styles),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildPlayerGroups(
    AppLocalizations l10n,
    AppColors colors,
    AppTextStyles styles,
  ) {
    final taken = _fillingSecondary ? _primary : _secondary;
    final selected = _fillingSecondary ? _secondary : _primary;
    final candidates = widget.players
        .where((player) => player.stableId != taken?.stableId)
        .toList();
    final inMatch = candidates
        .where((player) => widget.matchDayPlayerIds.contains(player.stableId))
        .toList();
    final rest = candidates
        .where((player) => !widget.matchDayPlayerIds.contains(player.stableId))
        .toList();
    // Without anybody marked as playing there is nothing to group by.
    final grouped = inMatch.isNotEmpty && rest.isNotEmpty;

    Widget group(List<MatchPlayer> players) => _PlayerGroup(
          players: players,
          selected: selected,
          enabled: !_isSaving,
          onSelect: _selectPlayer,
        );

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(left: Spacing.xs, bottom: Spacing.sm),
          child: Text(
            text,
            style: styles.caption1.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

    if (!grouped) return [group(candidates)];
    return [
      label(l10n.matchEventPlayersInMatch),
      group(inMatch),
      const SizedBox(height: Spacing.md),
      label(l10n.matchEventPlayersRest),
      group(rest),
    ];
  }

  Widget _buildBottomBar(
    AppLocalizations l10n,
    AppColors colors,
    AppTextStyles styles,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(
          top: BorderSide(color: colors.grey4.withValues(alpha: 0.2)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
          Spacing.md, Spacing.itemGap, Spacing.md, Spacing.itemGap),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.matchEventMinuteLabel,
                  style: styles.body3.copyWith(color: colors.textSecondary),
                ),
              ),
              SizedBox(
                width: 96,
                child: TextField(
                  key: const ValueKey('match-event-minute-field'),
                  controller: _minuteController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  style: styles.bodyBold,
                  decoration: InputDecoration(
                    hintText: '–',
                    suffixText: "'",
                    isDense: true,
                    filled: true,
                    fillColor: colors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: Spacing.itemGap, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius:
                          BorderRadius.circular(Spacing.borderRadiusMedium),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.itemGap),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Button(
                  key: const ValueKey('match-event-save-and-add'),
                  buttonText: l10n.matchEventSaveAndAddAnother,
                  variant: ButtonVariant.secondary,
                  width: double.infinity,
                  enabled: _canSave,
                  onPressed: () => _save(addAnother: true),
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                flex: 2,
                child: Button(
                  key: const ValueKey('match-event-save'),
                  buttonText: l10n.matchEventSave,
                  width: double.infinity,
                  enabled: _canSave || _isSaving,
                  loading: _isSaving,
                  onPressed: () => _save(addAnother: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final (IconData, Color) icon;
  final bool selected;
  final VoidCallback? onTap;

  const _TypeChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final radius = BorderRadius.circular(Spacing.borderRadiusFull);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.black : colors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon.$1, size: 16, color: icon.$2),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: styles.body3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? colors.white : colors.black,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the event's players: who it is, or that it still needs picking.
/// The outlined slot is the one the list below fills.
class _PlayerSlot extends StatelessWidget {
  final String label;
  final MatchPlayer? player;
  final bool active;
  final VoidCallback? onTap;
  final VoidCallback onClear;

  const _PlayerSlot({
    super.key,
    required this.label,
    required this.player,
    required this.active,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final radius = BorderRadius.circular(Spacing.borderRadiusMedium);
    final player = this.player;

    return Opacity(
      opacity: onTap == null && player == null ? 0.55 : 1,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: active ? colors.grass : AppColors.transparent,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.caption1
                            .copyWith(color: colors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        player?.name ?? l10n.matchEventChoosePlayer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.bodyBold.copyWith(
                          color: player == null
                              ? colors.textSecondary
                              : colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (player != null)
                  IconButton(
                    tooltip: l10n.matchEventClearPlayer(player.name),
                    visualDensity: VisualDensity.compact,
                    onPressed: onClear,
                    icon: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 20,
                      color: colors.grey4,
                    ),
                  )
                else
                  const SizedBox(width: 8, height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayerGroup extends StatelessWidget {
  final List<MatchPlayer> players;
  final MatchPlayer? selected;
  final bool enabled;
  final ValueChanged<MatchPlayer> onSelect;

  const _PlayerGroup({
    required this.players,
    required this.selected,
    required this.enabled,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(Spacing.borderRadius),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < players.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 60,
                color: colors.grey4.withValues(alpha: 0.2),
              ),
            _row(players[i], l10n, colors, styles),
          ],
        ],
      ),
    );
  }

  Widget _row(
    MatchPlayer player,
    AppLocalizations l10n,
    AppColors colors,
    AppTextStyles styles,
  ) {
    final isSelected = selected?.stableId == player.stableId;

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        key: ValueKey('match-event-player-${player.stableId}'),
        onTap: enabled ? () => onSelect(player) : null,
        child: ColoredBox(
          color: isSelected ? colors.successSurface : AppColors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: Spacing.itemGap, vertical: 10),
            child: Row(
              children: [
                AppAvatar.forName(player.name, radius: 18),
                const SizedBox(width: Spacing.itemGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: styles.bodyBold,
                      ),
                      if (player.isExternal)
                        Text(
                          l10n.externalPlayerTag,
                          style: styles.caption1
                              .copyWith(color: colors.textSecondary),
                        ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    CupertinoIcons.checkmark_alt,
                    size: 20,
                    color: colors.successForeground,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpponentGoalNote extends StatelessWidget {
  final String? opponentName;

  const _OpponentGoalNote({required this.opponentName});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final opponent = opponentName?.trim() ?? '';

    return Container(
      key: const ValueKey('match-event-opponent-goal-note'),
      width: double.infinity,
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(Spacing.borderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            opponent.isEmpty
                ? l10n.matchEventOpponentGoal
                : l10n.matchEventOpponentGoalFor(opponent),
            style: styles.bodyBold,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            l10n.matchEventOpponentGoalHint,
            style: styles.body3.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}
