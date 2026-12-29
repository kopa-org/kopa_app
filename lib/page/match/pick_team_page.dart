import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/dialog/lineup_unsaved_changes_dialog.dart';
import 'package:kopa/component/match/match_editor_scaffold.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/player/player_grid.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';

/// "Udtag hold": a leader picks the team by tapping shirts, and decides
/// whether everybody sees it. Pops with true when something was saved.
class PickTeamPage extends StatefulWidget {
  final MatchTeam team;

  const PickTeamPage({super.key, required this.team});

  /// Over the tab bar, like the other full-screen editors.
  static Future<bool> open(BuildContext context, MatchTeam team) async =>
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => PickTeamPage(team: team),
        ),
      ) ??
      false;

  @override
  State<PickTeamPage> createState() => _PickTeamPageState();
}

class _PickTeamPageState extends State<PickTeamPage> {
  late final List<MatchPlayer> _players = [...widget.team.pickable];

  /// What the server has for each player, kept up to date while saving so
  /// that a second try only sends what is left. Null when nobody has decided.
  /// A signed-up leader is picked from the start, also before there is a team.
  late final Map<int, bool?> _saved = {
    // Without an answer a player is not picked when the coach picks from the
    // squad, so there is nothing to send. Of those who signed up it is
    // undecided.
    if (widget.team.match.usesSquadSelection)
      for (final player in _players) player.userId!: false,
    for (final attendance in widget.team.match.attendingAttendanceDetails)
      attendance.userDetails.id: attendance.isSelected,
  };
  late bool _savedVisible = widget.team.match.lineupVisible;

  late final Set<int> _initial = {...widget.team.pickedUserIds};
  late final Set<int> _picked = {..._initial};

  // A new team is shown when it is saved; one that is being kept hidden
  // stays hidden until the leader says otherwise.
  late bool _visible = widget.team.isPicked ? _savedVisible : true;
  bool _isSaving = false;
  bool _savedSomething = false;

  /// A training has no such setting.
  bool get _hasVisibility => widget.team.match.isMatch;

  bool get _isChanged =>
      _picked.length != _initial.length ||
      !_picked.containsAll(_initial) ||
      (_hasVisibility && widget.team.isPicked && _visible != _savedVisible);

  void _toggle(int userId) => setState(() {
        if (!_picked.remove(userId)) _picked.add(userId);
      });

  void _toggleAll() => setState(() {
        final isAll = _picked.length == _players.length;
        _picked.clear();
        if (!isAll) _picked.addAll(_players.map((player) => player.userId!));
      });

  Future<void> _close() async {
    if (_isSaving) return;
    if (_isChanged) {
      final action = await showAdaptiveDialog<LineupUnsavedChangesAction>(
        context: context,
        builder: (context) => LineupUnsavedChangesDialog(
          title: AppLocalizations.of(context)!.pickTeamUnsaved,
        ),
      );
      if (!mounted || action == null) return;
      if (action == LineupUnsavedChangesAction.save && _picked.isNotEmpty) {
        return _save();
      }
      if (action == LineupUnsavedChangesAction.save) return;
    }
    Navigator.of(context).pop(_savedSomething);
  }

  Future<void> _save() async {
    if (_isSaving || _picked.isEmpty) return;
    setState(() => _isSaving = true);
    final matchId = widget.team.match.id;

    Future<void> setVisible(bool visible) async {
      if (!_hasVisibility || _savedVisible == visible) return;
      await MatchRepository.updateMatchLineupVisibility(matchId, visible);
      _savedVisible = visible;
      _savedSomething = true;
    }

    // Everybody gets an answer, also the ones left out: without one they
    // would count as having played.
    final withdrew = <String>[];
    Future<void> select(bool isSelected) async {
      for (final player in [..._players]) {
        final id = player.userId!;
        if (_picked.contains(id) != isSelected || _saved[id] == isSelected) {
          continue;
        }
        try {
          await MatchRepository.updateAttendanceSelection(
            matchId,
            id,
            isSelected,
          );
          _saved[id] = isSelected;
        } on PlayerWithdrewException {
          if (_picked.remove(id)) withdrew.add(firstNameOf(player.name));
          _players.remove(player);
        }
        _savedSomething = true;
      }
    }

    try {
      // Hidden first and shown last, so nobody sees a half-finished team.
      if (!_visible) await setVisible(false);
      await select(false);
      await select(true);
      if (withdrew.isNotEmpty && mounted) {
        AppMessenger.of(context).show(AppLocalizations.of(context)!
            .pickTeamWithdrew(withdrew.join(', ')));
      }
      if (_picked.isEmpty) {
        // Everybody who was picked has withdrawn: there is no team to show.
        if (mounted) setState(() => _isSaving = false);
        return;
      }
      if (_visible) await setVisible(true);
      AppAnalytics.logEvent(
        'match_team_picked',
        parameters: {'count': _picked.length, 'is_visible': _visible},
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      // Match details fetches again, as part of it may have been saved.
      _savedSomething = true;
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.pickTeamFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final count = _picked.length;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: MatchEditorScaffold(
        title: l10n.matchTeamPick,
        onClose: _isSaving ? null : _close,
        body: Column(
          children: [
            _PickedCount(
              count: count,
              available: _players.length,
              onToggleAll: _isSaving || _players.isEmpty ? null : _toggleAll,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    KopaCard(
                      padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
                      child: _players.isEmpty
                          ? Text(l10n.pickTeamNobody)
                          : _Shirts(
                              players: _players,
                              picked: _picked,
                              onTap: _isSaving ? null : _toggle,
                            ),
                    ),
                    if (_cannotPick(l10n) case final names?)
                      _CannotPick(names: names),
                  ],
                ),
              ),
            ),
          ],
        ),
        panel: [
          if (_hasVisibility)
            _VisibilitySwitch(
              value: _visible,
              isAlreadyShown: _savedVisible,
              onChanged: _isSaving
                  ? null
                  : (visible) => setState(() => _visible = visible),
            ),
          SizedBox(
            height: 56 + MediaQuery.textScalerOf(context).scale(18) - 18,
            child: Button(
              key: const ValueKey('pick-team-save'),
              width: double.infinity,
              buttonText:
                  count == 0 ? l10n.pickTeamSaveNone : l10n.pickTeamSave(count),
              enabled: count > 0,
              loading: _isSaving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }

  /// Everybody who is missing from the shirts, with the reason.
  String? _cannotPick(AppLocalizations l10n) {
    final names = [
      for (final player in widget.team.missingAnswer)
        l10n.pickTeamNoAnswer(firstNameOf(player.name)),
      for (final player in widget.team.declined)
        l10n.pickTeamDeclined(firstNameOf(player.name)),
    ];
    return names.isEmpty ? null : l10n.pickTeamCannot(names.join(', '));
  }
}

class _CannotPick extends StatelessWidget {
  final String names;

  const _CannotPick({required this.names});

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        names,
        style: styles.body3.copyWith(
          fontSize: 14,
          height: 1.4,
          color: AppColors.of(context).textSecondary,
        ),
      ),
    );
  }
}

class _PickedCount extends StatelessWidget {
  final int count;
  final int available;
  final VoidCallback? onToggleAll;

  const _PickedCount({
    required this.count,
    required this.available,
    required this.onToggleAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: MergeSemantics(
              child: Row(
                spacing: 12,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 40),
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      layoutBuilder: (current, _) =>
                          current ?? const SizedBox.shrink(),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0, .35),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        '$count',
                        key: ValueKey(count),
                        textScaler: TextScaler.noScaling,
                        style: styles.h2.copyWith(
                          fontSize: 64,
                          height: 1,
                          letterSpacing: -2.5,
                          fontWeight: FontWeight.w800,
                          color: colors.dirt,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          l10n.pickTeamSelected,
                          style: styles.bodyBold.copyWith(
                            fontSize: 16,
                            height: 1.2,
                            letterSpacing: 0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l10n.pickTeamOf(available),
                          style: styles.body3.copyWith(
                            fontSize: 14,
                            height: 1.2,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Button(
            key: const ValueKey('pick-team-all'),
            buttonText: available > 0 && count == available
                ? l10n.pickTeamClear
                : l10n.matchSelectAll,
            variant: ButtonVariant.secondary,
            enabled: onToggleAll != null,
            onPressed: () => onToggleAll?.call(),
          ),
        ],
      ),
    );
  }
}

/// The shirts, by the line the players play in.
class _Shirts extends StatelessWidget {
  final List<MatchPlayer> players;
  final Set<int> picked;
  final ValueChanged<int>? onTap;

  const _Shirts({
    required this.players,
    required this.picked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Four in a row, or three when the names need the room.
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.5 ? 3 : 4;
    final byLine = {
      for (final line in PlayerLine.values)
        line: [
          for (final player in players)
            if (PlayerLine.of(player.position) == line) player,
        ],
    }..removeWhere((_, players) => players.isEmpty);

    // A lone goalkeeper shares the row with the defence.
    final keepers = byLine[PlayerLine.goalkeeper]?.length ?? 0;
    final defenders = byLine[PlayerLine.defence]?.length ?? 0;
    final sharesRow =
        keepers > 0 && defenders > 0 && keepers + defenders <= columns;

    return LayoutBuilder(builder: (context, constraints) {
      final cell = constraints.maxWidth / columns;

      Widget line(PlayerLine line, {int? span}) => SizedBox(
            width: cell * (span ?? columns),
            child: _Line(
              label: switch (line) {
                PlayerLine.goalkeeper => l10n.uiGoalkeeper,
                PlayerLine.defence => l10n.uiDefence,
                PlayerLine.midfield => l10n.uiMidfield,
                PlayerLine.attack => l10n.uiAttack,
                PlayerLine.unknown => l10n.pickTeamOtherLine,
              },
              players: byLine[line]!,
              cellWidth: cell,
              picked: picked,
              onTap: onTap,
            ),
          );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          if (sharesRow)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(PlayerLine.goalkeeper, span: keepers),
                line(PlayerLine.defence, span: columns - keepers),
              ],
            ),
          for (final key in byLine.keys)
            if (!sharesRow ||
                (key != PlayerLine.goalkeeper && key != PlayerLine.defence))
              line(key),
        ],
      );
    });
  }
}

class _Line extends StatelessWidget {
  final String label;
  final List<MatchPlayer> players;
  final double cellWidth;
  final Set<int> picked;
  final ValueChanged<int>? onTap;

  const _Line({
    required this.label,
    required this.players,
    required this.cellWidth,
    required this.picked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Semantics(
            header: true,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: styles.body3.copyWith(
                fontSize: 14,
                height: 1.2,
                color: AppColors.of(context).textSecondary,
              ),
            ),
          ),
        ),
        Wrap(
          runSpacing: 6,
          children: [
            for (final player in players)
              SizedBox(
                width: cellWidth,
                child: _Shirt(
                  key: ValueKey('pick-player-${player.userId}'),
                  player: player,
                  isPicked: picked.contains(player.userId),
                  onTap: onTap == null ? null : () => onTap!(player.userId!),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Shirt extends StatefulWidget {
  final MatchPlayer player;
  final bool isPicked;
  final VoidCallback? onTap;

  const _Shirt({
    super.key,
    required this.player,
    required this.isPicked,
    required this.onTap,
  });

  @override
  State<_Shirt> createState() => _ShirtState();
}

class _ShirtState extends State<_Shirt> with SingleTickerProviderStateMixin {
  late final _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.14), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.14, end: 1.0), weight: 60),
  ]).animate(CurvedAnimation(parent: _bump, curve: Curves.easeOut));

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  void _tap() {
    if (!widget.isPicked && !MediaQuery.disableAnimationsOf(context)) {
      _bump.forward(from: 0);
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final player = widget.player;
    final onTap = widget.onTap == null ? null : _tap;

    return Semantics(
      button: true,
      selected: widget.isPicked,
      label: widget.isPicked
          ? l10n.pickTeamRemove(player.name)
          : l10n.pickTeamAdd(player.name),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            spacing: 6,
            children: [
              ScaleTransition(
                scale: _scale,
                child: widget.isPicked
                    ? PlayerShirt(
                        name: player.name,
                        position: player.position,
                        width: 66,
                      )
                    : PlayerShirt.empty(name: player.name, width: 66),
              ),
              Text(
                firstNameOf(player.name),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: styles.body.copyWith(
                  fontSize: 14,
                  height: 1.1,
                  letterSpacing: 0,
                  fontWeight:
                      widget.isPicked ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VisibilitySwitch extends StatelessWidget {
  final bool value;
  final bool isAlreadyShown;
  final ValueChanged<bool>? onChanged;

  const _VisibilitySwitch({
    required this.value,
    required this.isAlreadyShown,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final onChanged = this.onChanged;

    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        l10n.pickTeamShow,
                        style: styles.bodyBold.copyWith(
                          fontSize: 16,
                          height: 1.25,
                          letterSpacing: 0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        !value
                            ? l10n.pickTeamShowOff
                            : isAlreadyShown
                                ? l10n.pickTeamShowAlready
                                : l10n.pickTeamShowOn,
                        style: styles.body3.copyWith(
                          fontSize: 14,
                          height: 1.25,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  key: const ValueKey('pick-team-visible'),
                  value: value,
                  activeTrackColor: colors.grass,
                  onChanged: onChanged,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
