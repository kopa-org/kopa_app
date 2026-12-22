import 'package:kopa/component/adaptive/app_message.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/timeline/timeline_item.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

class _TimelineEventItem {
  final String title;
  final String timeLabel;
  final IconData icon;
  final Color? iconColor;
  final String? subtitle;

  /// Read out before the title when the row shows no text for the type.
  final String? semanticLabel;

  /// Drawn in a lighter tone: something that happened to the other team.
  final bool muted;

  const _TimelineEventItem({
    required this.title,
    required this.timeLabel,
    required this.icon,
    this.iconColor,
    this.subtitle,
    this.semanticLabel,
    this.muted = false,
  });

  /// The player is the title and the icon tells what happened, so the type
  /// is only spelled out where the icon alone would be unclear.
  factory _TimelineEventItem.from(
    MatchEventDetails event,
    AppLocalizations l10n,
    AppColors colors, {
    String? opponentName,
  }) {
    final minute = event.minute != null ? "${event.minute}'" : '';
    final player = event.goalscorerUserName;
    switch (event.type) {
      case MatchEventType.goal:
        return _TimelineEventItem(
          title: player,
          semanticLabel: l10n.matchTimelineGoal,
          timeLabel: minute,
          icon: Icons.sports_soccer,
          subtitle: event.assistMakerUserName == null
              ? null
              : l10n.matchEventAssistedBy(event.assistMakerUserName!),
        );
      case MatchEventType.opponentGoal:
        final opponent = opponentName?.trim() ?? '';
        return _TimelineEventItem(
          title: opponent.isEmpty
              ? l10n.matchEventOpponentGoal
              : l10n.matchEventOpponentGoalFor(opponent),
          timeLabel: minute,
          icon: Icons.sports_soccer,
          iconColor: colors.grey4,
          muted: true,
        );
      case MatchEventType.yellowCard:
      case MatchEventType.redCard:
        final yellow = event.type == MatchEventType.yellowCard;
        return _TimelineEventItem(
          title: player,
          timeLabel: minute,
          icon: Icons.square,
          iconColor: yellow ? colors.sun : colors.error,
          subtitle: yellow ? l10n.matchEventYellowCard : l10n.matchEventRedCard,
        );
      case MatchEventType.substitution:
        return _TimelineEventItem(
          title: player,
          semanticLabel: l10n.matchTimelineSubstitution,
          timeLabel: minute,
          icon: Icons.swap_horiz,
          subtitle: l10n.matchEventPlayerOff(event.assistMakerUserName ?? '?'),
        );
      case MatchEventType.penaltyKick:
        return _TimelineEventItem(
          title: player,
          timeLabel: minute,
          icon: Icons.sports_soccer,
          iconColor: colors.sunset,
          subtitle: l10n.matchEventPenalty,
        );
    }
  }
}

class MatchEventsTimeline extends StatefulWidget {
  final List<MatchEventDetails> events;
  final bool canAddEvent;
  final bool canReorderEvents;
  final VoidCallback onAddEvent;
  final bool showFullTime;
  final bool showTitle;
  final ValueChanged<int>? onDeleteEvent;
  final Future<void> Function(List<int>)? onReorderEvents;

  /// Named on the other team's goals, e.g. "Mål til B.93".
  final String? opponentName;

  const MatchEventsTimeline({
    super.key,
    required this.events,
    required this.canAddEvent,
    required this.canReorderEvents,
    required this.onAddEvent,
    this.showFullTime = true,
    this.showTitle = true,
    required this.onDeleteEvent,
    required this.onReorderEvents,
    this.opponentName,
  });

  @override
  State<MatchEventsTimeline> createState() => _MatchEventsTimelineState();
}

class _MatchEventsTimelineState extends State<MatchEventsTimeline> {
  late List<MatchEventDetails> _events;
  bool _savingOrder = false;

  @override
  void initState() {
    super.initState();
    _events = _sortMatchEvents(widget.events);
  }

  @override
  void didUpdateWidget(covariant MatchEventsTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.events, widget.events)) {
      _events = _sortMatchEvents(widget.events);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_events.isEmpty) {
      return _MatchTimelineEmptyState(
        canAddEvent: widget.canAddEvent,
        onAddEvent: widget.onAddEvent,
      );
    }

    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showTitle) ...[
          Text(
            l10n.matchEventTimelineTitle,
            style: styles.subtitle1.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
        ],
        KopaCard(
          borderRadius: Spacing.borderRadiusLargeIncreased,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TimelineItem(
                title: l10n.matchTimelineKickoff,
                time: '0\'',
                icon: Icons.play_arrow,
              ),
              ReorderableListView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: _events.length,
                onReorder: _reorderEvents,
                itemBuilder: (context, index) => _buildEventItem(
                  context,
                  _events[index],
                  index,
                  l10n,
                ),
              ),
              if (widget.showFullTime)
                TimelineItem(
                  title: l10n.matchTimelineFullTime,
                  time: '90\'',
                  icon: Icons.flag,
                  isLast: true,
                ),
            ],
          ),
        ),
        if (widget.canAddEvent) ...[
          const SizedBox(height: Spacing.lg),
          _AddMatchEventOutlineButton(onPressed: widget.onAddEvent),
        ],
      ],
    );
  }

  Widget _buildEventItem(
    BuildContext context,
    MatchEventDetails event,
    int index,
    AppLocalizations l10n,
  ) {
    final item = _TimelineEventItem.from(
      event,
      l10n,
      AppColors.of(context),
      opponentName: widget.opponentName,
    );
    final trailing = <Widget>[];

    if (widget.onDeleteEvent != null) {
      trailing.add(
        IconButton(
          key: ValueKey('delete-match-event-${event.id}'),
          tooltip: l10n.commonDelete,
          icon: const Icon(CupertinoIcons.delete),
          onPressed: () => widget.onDeleteEvent!(event.id),
        ),
      );
    }

    if (widget.canReorderEvents &&
        widget.onReorderEvents != null &&
        _events.length > 1 &&
        !_savingOrder) {
      trailing.add(
        ReorderableDragStartListener(
          index: index,
          child: Tooltip(
            message: l10n.matchEventReorderTooltip,
            // A long-press tooltip wins the gesture arena before a held
            // handle can start dragging. Keep hover help without consuming
            // the touch gesture.
            triggerMode: TooltipTriggerMode.manual,
            child: const SizedBox(
              width: 40,
              height: 48,
              child: Icon(Icons.drag_handle),
            ),
          ),
        ),
      );
    }

    return TimelineItem(
      key: ValueKey('match-event-timeline-${event.id}'),
      title: item.title,
      semanticLabel: item.semanticLabel,
      muted: item.muted,
      time: item.timeLabel,
      icon: item.icon,
      iconColor: item.iconColor,
      isLast: !widget.showFullTime && index == _events.length - 1,
      subtitle: item.subtitle,
      trailing: trailing.isEmpty
          ? null
          : Row(mainAxisSize: MainAxisSize.min, children: trailing),
    );
  }

  Future<void> _reorderEvents(int oldIndex, int newIndex) async {
    if (_savingOrder ||
        oldIndex == newIndex ||
        widget.onReorderEvents == null) {
      return;
    }

    final adjustedIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    if (adjustedIndex == oldIndex) return;

    final previousEvents = List<MatchEventDetails>.of(_events);
    final reorderedEvents = List<MatchEventDetails>.of(_events);
    final movedEvent = reorderedEvents.removeAt(oldIndex);
    reorderedEvents.insert(adjustedIndex, movedEvent);

    setState(() {
      _events = reorderedEvents;
      _savingOrder = true;
    });

    try {
      await widget.onReorderEvents!(
        reorderedEvents.map((event) => event.id).toList(growable: false),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _events = previousEvents;
      });
      AppMessenger.of(context)
          .show(AppLocalizations.of(context)!.matchEventReorderFailed);
    } finally {
      if (mounted) {
        setState(() {
          _savingOrder = false;
        });
      }
    }
  }
}

List<MatchEventDetails> _sortMatchEvents(List<MatchEventDetails> events) {
  final hasSavedOrder = events.every((event) => event.sortOrder != null);
  final sortedEvents = List<MatchEventDetails>.of(events);

  sortedEvents.sort((a, b) {
    if (hasSavedOrder) {
      final orderComparison = a.sortOrder!.compareTo(b.sortOrder!);
      if (orderComparison != 0) return orderComparison;
    }

    final minuteComparison = (a.minute ?? 0).compareTo(b.minute ?? 0);
    if (minuteComparison != 0) return minuteComparison;
    return a.id.compareTo(b.id);
  });

  return sortedEvents;
}

class _MatchTimelineEmptyState extends StatelessWidget {
  final bool canAddEvent;
  final VoidCallback onAddEvent;

  const _MatchTimelineEmptyState({
    required this.canAddEvent,
    required this.onAddEvent,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return KopaCard(
      borderRadius: Spacing.borderRadiusLargeIncreased,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: colors.offWhite,
              borderRadius: BorderRadius.circular(40),
            ),
            child: Icon(
              CupertinoIcons.list_bullet_indent,
              color: colors.primary,
              size: 38,
            ),
          ),
          const SizedBox(height: Spacing.lg),
          Text(
            AppLocalizations.of(context)!.matchEventEmptyTitle,
            style: styles.subtitle1.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Spacing.sm),
          Text(
            AppLocalizations.of(context)!.matchEventEmptyDescription,
            style: styles.body3.copyWith(color: colors.dirt),
            textAlign: TextAlign.center,
          ),
          if (canAddEvent) ...[
            const SizedBox(height: Spacing.lg),
            _AddMatchEventButton(onPressed: onAddEvent),
          ],
        ],
      ),
    );
  }
}

class _AddMatchEventButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddMatchEventButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: colors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          AppLocalizations.of(context)!.matchEventAddAction,
          style: styles.body1.copyWith(
            color: AppColors.of(context).white,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _AddMatchEventOutlineButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddMatchEventOutlineButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: colors.primary, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          AppLocalizations.of(context)!.matchEventAddAction,
          style: styles.body1.copyWith(
            color: colors.primary,
            fontWeight: FontWeight.w800,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
