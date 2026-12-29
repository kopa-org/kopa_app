import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/button/text_action.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Kampforløb": what happened in the match, ours on the left and theirs on
/// the right of a line. "Rediger" turns it into a list where events are
/// added, moved and deleted.
class MatchEventsTimeline extends StatefulWidget {
  final List<MatchEventDetails> events;
  final bool canAddEvent;
  final bool canReorderEvents;
  final VoidCallback onAddEvent;

  /// Has no effect: the timeline no longer shows kick-off and full time.
  /// Goes when the last caller stops passing it.
  final bool showFullTime;
  final bool showTitle;
  final ValueChanged<int>? onDeleteEvent;
  final Future<void> Function(List<int>)? onReorderEvents;

  /// Named on the other team's goals.
  final String? opponentName;

  const MatchEventsTimeline({
    super.key,
    required this.events,
    required this.canAddEvent,
    required this.canReorderEvents,
    required this.onAddEvent,
    this.showFullTime = false,
    this.showTitle = true,
    required this.onDeleteEvent,
    required this.onReorderEvents,
    this.opponentName,
  });

  @override
  State<MatchEventsTimeline> createState() => _MatchEventsTimelineState();
}

class _MatchEventsTimelineState extends State<MatchEventsTimeline> {
  late List<MatchEventDetails> _events = _sorted(widget.events);
  bool _editing = false;
  bool _savingOrder = false;

  bool get _canEdit =>
      widget.canAddEvent ||
      widget.onDeleteEvent != null ||
      (widget.canReorderEvents && widget.onReorderEvents != null);

  @override
  void didUpdateWidget(covariant MatchEventsTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.events, widget.events)) {
      _events = _sorted(widget.events);
      if (_events.isEmpty) _editing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rows = _rows(l10n);
    final editAction = _events.isEmpty || !_canEdit
        ? null
        : TextAction(
            key: const ValueKey('match-timeline-edit'),
            text:
                _editing ? l10n.matchTimelineEditDone : l10n.matchTimelineEdit,
            padding: EdgeInsets.zero,
            onPressed: () => setState(() => _editing = !_editing),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showTitle)
          SectionHeader(
            title: l10n.matchEventTimelineTitle,
            trailing: editAction,
          )
        else if (editAction != null)
          Align(alignment: Alignment.centerRight, child: editAction),
        const SizedBox(height: 2),
        if (_events.isEmpty)
          _EmptyTimeline(
            onAddEvent: widget.canAddEvent ? widget.onAddEvent : null,
          )
        else if (_editing)
          _editList(l10n, rows)
        else
          _Timeline(rows: rows),
      ],
    );
  }

  List<_EventRow> _rows(AppLocalizations l10n) {
    MatchPlayer? player(int? userId, int? externalId, String? name) =>
        name == null || (userId == null && externalId == null)
            ? null
            : MatchPlayer(
                userId: userId,
                externalPlayerId: userId == null ? externalId : null,
                name: name,
              );
    final firsts = {
      for (final event in _events)
        event.id: player(event.goalscorerUserId,
            event.goalscorerExternalPlayerId, event.goalscorerUserName),
    };
    final seconds = {
      for (final event in _events)
        event.id: player(event.assistMakerUserId,
            event.assistMakerExternalPlayerId, event.assistMakerUserName),
    };
    final everybody = [...firsts.values.nonNulls, ...seconds.values.nonNulls];
    String nameOf(MatchPlayer? player, String? fallback) =>
        player == null ? fallback ?? '?' : shortNameOf(player, everybody);

    return [
      for (final event in _events)
        _EventRow.of(
          event,
          l10n,
          player: nameOf(firsts[event.id], event.goalscorerUserName),
          second: event.assistMakerUserName == null
              ? null
              : nameOf(seconds[event.id], event.assistMakerUserName),
          opponentName: widget.opponentName,
        ),
    ];
  }

  Widget _editList(AppLocalizations l10n, List<_EventRow> rows) {
    final colors = AppColors.of(context);
    final canMove = widget.canReorderEvents &&
        widget.onReorderEvents != null &&
        rows.length > 1;

    Widget row(int index) {
      final row = rows[index];
      return Padding(
        key: ValueKey('match-event-timeline-${row.event.id}'),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            _EventMark(row.event.type),
            const SizedBox(width: 12),
            Expanded(child: _EventText(row: row, showMinute: true)),
            if (widget.onDeleteEvent case final delete?)
              IconButton(
                key: ValueKey('delete-match-event-${row.event.id}'),
                tooltip: l10n.matchEventDelete,
                icon: KopaIcon(KopaIcons.trash,
                    size: 20, color: colors.textSecondary),
                onPressed: () => delete(row.event.id),
              ),
            if (canMove)
              ReorderableDragStartListener(
                index: index,
                enabled: !_savingOrder,
                child: Tooltip(
                  message: l10n.matchEventReorderTooltip,
                  // A long-press tooltip wins the gesture arena before a held
                  // handle can start dragging. Keep hover help without
                  // consuming the touch gesture.
                  triggerMode: TooltipTriggerMode.manual,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.drag_handle, color: colors.textSecondary),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return KopaCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReorderableListView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: rows.length,
            onReorder: _reorder,
            itemBuilder: (_, index) => row(index),
          ),
          if (widget.canAddEvent)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 12, 0),
              child: Button(
                buttonText: l10n.matchEventAddAction,
                variant: ButtonVariant.secondary,
                backgroundColor: colors.background,
                onPressed: widget.onAddEvent,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final save = widget.onReorderEvents;
    if (_savingOrder || save == null) return;
    final target = newIndex > oldIndex ? newIndex - 1 : newIndex;
    if (target == oldIndex) return;

    final before = _events;
    final after = [..._events];
    after.insert(target, after.removeAt(oldIndex));
    setState(() {
      _events = after;
      _savingOrder = true;
    });

    try {
      await save([for (final event in after) event.id]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _events = before);
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.matchEventReorderFailed);
    } finally {
      if (mounted) setState(() => _savingOrder = false);
    }
  }
}

List<MatchEventDetails> _sorted(List<MatchEventDetails> events) {
  final hasSavedOrder = events.every((event) => event.sortOrder != null);
  return [...events]..sort((a, b) {
      if (hasSavedOrder) {
        final byOrder = a.sortOrder!.compareTo(b.sortOrder!);
        if (byOrder != 0) return byOrder;
      }
      final byMinute = (a.minute ?? 0).compareTo(b.minute ?? 0);
      return byMinute != 0 ? byMinute : a.id.compareTo(b.id);
    });
}

/// What one event says.
class _EventRow {
  final MatchEventDetails event;
  final String title;
  final String? subtitle;

  /// Read out first when the row has no text for what happened.
  final String? spoken;

  const _EventRow(this.event, this.title, {this.subtitle, this.spoken});

  bool get isOpponent => event.type == MatchEventType.opponentGoal;
  String get minute => event.minute == null ? '' : "${event.minute}'";

  factory _EventRow.of(
    MatchEventDetails event,
    AppLocalizations l10n, {
    required String player,
    required String? second,
    required String? opponentName,
  }) {
    switch (event.type) {
      case MatchEventType.goal:
        return _EventRow(
          event,
          player,
          spoken: l10n.matchTimelineGoal,
          subtitle: second == null ? null : l10n.matchTimelineAssist(second),
        );
      case MatchEventType.opponentGoal:
        final opponent = opponentName?.trim() ?? '';
        return opponent.isEmpty
            ? _EventRow(event, l10n.matchEventOpponentGoal)
            : _EventRow(event, opponent, spoken: l10n.matchTimelineGoal);
      case MatchEventType.yellowCard:
        return _EventRow(event, player, subtitle: l10n.matchEventYellowCard);
      case MatchEventType.redCard:
        return _EventRow(event, player, subtitle: l10n.matchEventRedCard);
      case MatchEventType.substitution:
        return _EventRow(
          event,
          player,
          spoken: l10n.matchTimelineSubstitution,
          subtitle: l10n.matchEventPlayerOff(second ?? '?'),
        );
      case MatchEventType.penaltyKick:
        return _EventRow(event, player, subtitle: l10n.matchEventPenalty);
    }
  }
}

class _Timeline extends StatelessWidget {
  final List<_EventRow> rows;

  const _Timeline({required this.rows});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    Widget line(_EventRow row) {
      final text = _EventText(
        row: row,
        align: row.isOpponent ? TextAlign.start : TextAlign.end,
      );
      final minute = Text(
        row.minute,
        textAlign: row.isOpponent ? TextAlign.end : TextAlign.start,
        style: styles.body3.copyWith(
          fontWeight: FontWeight.w700,
          color: colors.textSecondary,
        ),
      );
      return MergeSemantics(
        key: ValueKey('match-event-timeline-${row.event.id}'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: 12,
            children: [
              Expanded(child: row.isOpponent ? minute : text),
              _EventMark(row.event.type),
              Expanded(child: row.isOpponent ? text : minute),
            ],
          ),
        ),
      );
    }

    return KopaCard(
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 12,
            bottom: 12,
            width: 2,
            child: ColoredBox(color: colors.track),
          ),
          Column(children: [for (final row in rows) line(row)]),
        ],
      ),
    );
  }
}

class _EventText extends StatelessWidget {
  final _EventRow row;
  final TextAlign align;
  final bool showMinute;

  const _EventText({
    required this.row,
    this.align = TextAlign.start,
    this.showMinute = false,
  });

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final spoken = row.spoken;
    final subtitle = [
      if (showMinute && row.minute.isNotEmpty) row.minute,
      if (row.subtitle != null) row.subtitle!,
    ].join(' · ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          row.title,
          semanticsLabel: spoken == null ? null : '$spoken, ${row.title}',
          textAlign: align,
          style: styles.bodyBold.copyWith(height: 1.25, letterSpacing: 0),
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            textAlign: align,
            style: styles.body3
                .copyWith(color: AppColors.of(context).textSecondary),
          ),
      ],
    );
  }
}

/// What happened, as an icon and its colour. The timeline and the sheet that
/// adds an event share these, so a type looks the same in both.
(IconData, Color) matchEventIcon(AppColors colors, MatchEventType type) =>
    switch (type) {
      MatchEventType.goal => (Icons.sports_soccer, colors.primary),
      MatchEventType.opponentGoal => (Icons.sports_soccer, colors.grey4),
      MatchEventType.yellowCard => (Icons.square, colors.sun),
      MatchEventType.redCard => (Icons.square, colors.error),
      MatchEventType.substitution => (Icons.swap_horiz, colors.primary),
      MatchEventType.penaltyKick => (Icons.sports_soccer, colors.sunset),
    };

/// The icon in a white ring on the line.
class _EventMark extends StatelessWidget {
  final MatchEventType type;

  const _EventMark(this.type);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (icon, color) = matchEventIcon(colors, type);
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: colors.grey3),
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

class _EmptyTimeline extends StatelessWidget {
  final VoidCallback? onAddEvent;

  const _EmptyTimeline({required this.onAddEvent});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return KopaCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(l10n.matchEventEmptyTitle, style: styles.bodyBold),
          Text(
            l10n.matchEventEmptyDescription,
            style: styles.body3.copyWith(color: colors.textSecondary),
          ),
          if (onAddEvent case final onAddEvent?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Button(
                buttonText: l10n.matchEventAddAction,
                variant: ButtonVariant.secondary,
                backgroundColor: colors.background,
                onPressed: onAddEvent,
              ),
            ),
        ],
      ),
    );
  }
}
