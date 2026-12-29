import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/adaptive/app_action_sheet.dart';
import 'dart:async';

import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/match/formation_sheet.dart';
import 'package:kopa/component/match/lineup_editor_widgets.dart';
import 'package:kopa/component/match/match_editor_scaffold.dart';
import 'package:kopa/component/match/player_formation.dart';
import 'package:kopa/component/dialog/lineup_unsaved_changes_dialog.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/services/secure_storage_service.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/utils/crash_reporting.dart';

class LineupEditorPage extends StatefulWidget {
  final MatchDetails match;
  final int playerCount;

  const LineupEditorPage({
    super.key,
    required this.match,
    required this.playerCount,
  });

  @override
  State<LineupEditorPage> createState() => _LineupEditorPageState();
}

class _LineupEditorPageState extends State<LineupEditorPage> {
  late String _formationLabel;
  late PlayerFormation _formation;
  late List<LineupPlayer?> _starters;
  late List<LineupPlayer> _bench;
  bool _saving = false;
  bool _hasUnsavedChanges = false;
  bool _showDragHint = false;
  String? _draggingName;

  @override
  void initState() {
    super.initState();
    _formationLabel = widget.match.formation;
    _formation = PlayerFormation.fromString(
      _formationLabel,
      playerCount: widget.playerCount,
    );
    _syncInitialPlayers();
    _loadDragHintPreference();
  }

  Future<void> _loadDragHintPreference() async {
    final hasSeenHint = await SecureStorageService.hasSeenLineupDragHint();
    if (!mounted || hasSeenHint) return;
    setState(() => _showDragHint = true);
  }

  void _syncInitialPlayers() {
    final waiting = {for (final a in widget.match.waitlist) a.id};
    final attending = (widget.match.attendanceDetailsList ?? [])
        .where((attendance) => attendance.isAttending)
        .where((attendance) => !waiting.contains(attendance.id))
        .map((attendance) => LineupPlayer.fromAttendance(
              attendance,
              // Players who sign themselves up are all in the match, so
              // nobody is left out by saving them on the bench.
              isInMatch: !widget.match.coachPicksTeam,
            ))
        .toList();
    attending.addAll(
      (widget.match.externalPlayerDetailsList ?? const [])
          .map(LineupPlayer.fromExternal),
    );

    _starters = List<LineupPlayer?>.filled(_formation.slots.length, null);

    // Only persisted slots are starters. New attendees stay on the bench
    // until the team leader places them manually.
    for (final player in attending) {
      final slot = player.lineupSlot;
      if (slot != null && slot >= 0 && slot < _starters.length) {
        _starters[slot] = player.copyWith(selected: true);
      }
    }

    final placedIds = _starters
        .whereType<LineupPlayer>()
        .map((player) => player.player.stableId)
        .toSet();

    _bench = attending
        .where((player) => !placedIds.contains(player.player.stableId))
        .toList()
      ..sort((a, b) {
        if (a.selected != b.selected) return a.selected ? -1 : 1;
        return a.player.name.compareTo(b.player.name);
      });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final dragging = _draggingName;

    return PopScope<MatchDetails>(
      canPop: !_saving && !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_attemptClose());
      },
      child: MatchEditorScaffold(
        title: l10n.matchMenuEditLineup,
        onClose: _saving ? null : _attemptClose,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            LineupEditorPitch(
              formation: _formation,
              starters: _starters,
              onDragStarted: _handleDragStarted,
              onDragEnd: _handleDragEnded,
              onAccept: _moveToSlot,
              onTap: _pickPlayerForSlot,
            ),
            const SizedBox(height: 12),
            // The hint and the formation give way to where the player goes.
            if (dragging != null)
              LineupEditorNote(
                text: l10n.uiMovePlayerReleaseToPlace(dragging),
                isActive: true,
              )
            else ...[
              Align(
                child: Button(
                  buttonText: l10n.uiEditFormation(_formation.label),
                  variant: ButtonVariant.secondary,
                  backgroundColor: colors.surface,
                  onPressed: _chooseFormation,
                ),
              ),
              if (_showDragHint) ...[
                const SizedBox(height: 8),
                LineupEditorNote(text: l10n.uiHoldAPlayerAndDragTo),
              ],
            ],
            const SizedBox(height: 20),
            LineupEditorBench(
              players: _bench,
              onDragStarted: _handleDragStarted,
              onDragEnd: _handleDragEnded,
              onAccept: _moveToBench,
            ),
          ],
        ),
        panel: [
          Button(
            key: const ValueKey('lineup-save'),
            width: double.infinity,
            buttonText: l10n.matchTasksSave,
            loading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  void _handleDragStarted(LineupPlayer player) {
    setState(() => _draggingName = player.player.name);
  }

  void _handleDragEnded() {
    if (!mounted) return;
    setState(() => _draggingName = null);
  }

  Future<void> _attemptClose() async {
    if (_saving) return;
    if (!_hasUnsavedChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    final action = await showAdaptiveDialog<LineupUnsavedChangesAction>(
      context: context,
      builder: (_) => const LineupUnsavedChangesDialog(),
    );
    if (!mounted || action == null) return;

    switch (action) {
      case LineupUnsavedChangesAction.save:
        await _save();
      case LineupUnsavedChangesAction.discard:
        setState(() => _hasUnsavedChanges = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop();
        });
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    setState(() => _saving = true);

    final lineup = <Map<String, dynamic>>[];
    for (var slot = 0; slot < _starters.length; slot++) {
      final player = _starters[slot];
      if (player == null) continue;
      lineup.add({
        if (player.player.userId != null) 'user_id': player.player.userId,
        if (player.player.externalPlayerId != null)
          'external_player_id': player.player.externalPlayerId,
        'lineup_slot': slot,
      });
    }
    for (final player in _bench.where((player) => player.selected)) {
      lineup.add({
        if (player.player.userId != null) 'user_id': player.player.userId,
        if (player.player.externalPlayerId != null)
          'external_player_id': player.player.externalPlayerId,
        'lineup_slot': null,
      });
    }

    try {
      final updatedMatch = await MatchRepository.updateMatchLineup(
        widget.match.id,
        _formation.label,
        lineup,
      );
      if (_showDragHint) {
        await SecureStorageService.setLineupDragHintSeen();
      }
      if (mounted) {
        setState(() {
          _hasUnsavedChanges = false;
          _saving = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) Navigator.of(context).pop(updatedMatch);
        });
      }
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.uiCouldNotSaveTheLineupTry);
    }
  }

  void _moveToSlot(LineupDragData data, int targetSlot) {
    setState(() {
      final sourceSlot = data.fromSlot;
      final dragged = _takeDraggedPlayer(data)?.copyWith(selected: true);
      if (dragged == null) return;

      _hasUnsavedChanges = true;
      final displaced = _starters[targetSlot];
      _starters[targetSlot] = dragged;
      if (displaced != null &&
          displaced.player.stableId != dragged.player.stableId) {
        if (sourceSlot != null && sourceSlot != targetSlot) {
          _starters[sourceSlot] = displaced.copyWith(selected: true);
        } else {
          _bench.add(displaced.copyWith(selected: true));
        }
      }
      _sortBench();
      _draggingName = null;
    });
  }

  void _moveToBench(LineupDragData data) {
    setState(() {
      final dragged = _takeDraggedPlayer(data)?.copyWith(selected: true);
      if (dragged == null) return;
      _hasUnsavedChanges = true;
      _bench.add(dragged);
      _sortBench();
      _draggingName = null;
    });
  }

  LineupPlayer? _takeDraggedPlayer(LineupDragData data) {
    if (data.fromSlot != null) {
      final slot = data.fromSlot!;
      if (slot < 0 || slot >= _starters.length) return null;
      final player = _starters[slot];
      _starters[slot] = null;
      return player;
    }

    final index = _bench.indexWhere(
      (player) => player.player.stableId == data.player.player.stableId,
    );
    if (index == -1) return data.player;
    return _bench.removeAt(index);
  }

  Future<void> _pickPlayerForSlot(int slot) async {
    final l10n = AppLocalizations.of(context)!;
    if (_bench.isEmpty) {
      AppMessenger.of(context).show(l10n.uiNoPlayersOnTheBench);
      return;
    }

    final selected = await showAppActionSheet<LineupPlayer>(
      context: context,
      title: l10n.uiChoosePlayer,
      cancelLabel: l10n.uiCancel,
      actions: [
        for (final player in _bench)
          AppSheetAction(value: player, label: player.player.name),
      ],
    );

    if (selected == null) return;
    _moveToSlot(LineupDragData(player: selected), slot);
  }

  Future<void> _chooseFormation() async {
    final selected = await showFormationSheet(
      context,
      current: _formation.label,
      playerCount: widget.playerCount,
    );

    if (selected == null || selected == _formation.label) return;

    setState(() {
      _hasUnsavedChanges = true;
      final existingStarters = List<LineupPlayer?>.from(_starters);
      final existingBench = List<LineupPlayer>.from(_bench);
      _formationLabel = selected;
      _formation = PlayerFormation.fromString(
        _formationLabel,
        playerCount: widget.playerCount,
      );
      _starters = List<LineupPlayer?>.filled(_formation.slots.length, null);
      for (var i = 0;
          i < _starters.length && i < existingStarters.length;
          i++) {
        _starters[i] = existingStarters[i];
      }
      _bench = [
        ...existingBench,
        ...existingStarters.skip(_starters.length).whereType<LineupPlayer>(),
      ];
      _sortBench();
    });
  }

  void _sortBench() {
    _bench.sort((a, b) {
      if (a.selected != b.selected) return a.selected ? -1 : 1;
      return a.player.name.compareTo(b.player.name);
    });
  }
}
