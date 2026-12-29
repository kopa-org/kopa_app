import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/match/match_answer_line.dart';
import 'package:kopa/component/match/match_events_timeline.dart';
import 'package:kopa/component/match/match_lineup_section.dart';
import 'package:kopa/component/match/match_page_scaffold.dart';
import 'package:kopa/component/match/match_tasks_section.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A training, or a match without a result: the answer, the team, the tasks
/// and the line-up.
class UpcomingMatchView extends StatefulWidget {
  final MatchTeam team;

  /// Starts scrolled down to the team.
  final bool opensAtTeam;
  final Widget headerAction;
  final Widget teamSection;
  final bool isAnswering;
  final Widget? bottomNavigationBar;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenMap;
  final ValueChanged<bool> onAnswer;

  /// Null while the match is still loading.
  final VoidCallback? onEditLineup;
  final VoidCallback onEnterResult;
  final VoidCallback onAddEvent;
  final ValueChanged<int> onDeleteEvent;
  final Future<void> Function(List<int>) onReorderEvents;

  const UpcomingMatchView({
    super.key,
    required this.team,
    this.opensAtTeam = false,
    required this.headerAction,
    required this.teamSection,
    required this.isAnswering,
    this.bottomNavigationBar,
    required this.onRefresh,
    required this.onOpenMap,
    required this.onAnswer,
    required this.onEditLineup,
    required this.onEnterResult,
    required this.onAddEvent,
    required this.onDeleteEvent,
    required this.onReorderEvents,
  });

  @override
  State<UpcomingMatchView> createState() => _UpcomingMatchViewState();
}

class _UpcomingMatchViewState extends State<UpcomingMatchView> {
  final _teamKey = GlobalKey();

  /// Waits for the players, so that there is something to scroll to.
  late bool _shouldOpenAtTeam = widget.opensAtTeam;

  @override
  void initState() {
    super.initState();
    _openAtTeam();
  }

  @override
  void didUpdateWidget(UpcomingMatchView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _openAtTeam();
  }

  void _openAtTeam() {
    if (!_shouldOpenAtTeam || widget.team.squad == null) return;
    _shouldOpenAtTeam = false;
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTeam());
  }

  void _scrollToTeam() {
    final context = _teamKey.currentContext;
    if (!mounted || context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final team = widget.team;
    final match = team.match;
    final notes = match.notes?.trim() ?? '';
    final hasKickedOff = match.isMatch && !match.date.isAfter(DateTime.now());

    return MatchPageScaffold(
      match: match,
      ownTeam: team.me.teamDetails,
      headerAction: widget.headerAction,
      onOpenMap: widget.onOpenMap,
      onRefresh: widget.onRefresh,
      bottomNavigationBar: widget.bottomNavigationBar,
      children: [
        if (hasKickedOff)
          Button(
            width: double.infinity,
            buttonText: l10n.matchRegisterResult,
            onPressed: widget.onEnterResult,
          ),
        MatchAnswerLine(
          status: team.status,
          going: [
            for (final player in team.players)
              (name: player.name, position: player.position),
          ],
          coachPicks: match.coachPicksTeam,
          queuePosition: team.queuePosition,
          isFull: team.isFull,
          isSaving: widget.isAnswering,
          canAnswer: team.canAnswer,
          onAccept: () => widget.onAnswer(true),
          onDecline: () => widget.onAnswer(false),
          onOpenTeam: _scrollToTeam,
        ),
        KeyedSubtree(key: _teamKey, child: widget.teamSection),
        if (notes.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              SectionHeader(title: l10n.uiNotes),
              KopaCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                child: Text(notes, style: styles.body),
              ),
            ],
          ),
        if (match.isMatch)
          // Together, as a player at a match without tasks sees no tasks and
          // no gap for them.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MatchTasksSection(
                key: ValueKey('match-tasks-${match.id}'),
                matchId: match.id,
                currentUserId: team.me.id,
                canManage: team.isLeader,
                isTeamOpen: match.coachPicksTeam && !team.showsPicked,
                squad: team.squad ?? const [],
                padding: const EdgeInsets.only(
                  bottom: MatchPageScaffold.sectionGap,
                ),
              ),
              MatchLineupSection(team: team, onEdit: widget.onEditLineup),
            ],
          ),
        if (hasKickedOff)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              SectionHeader(title: l10n.matchEventTimelineTitle),
              MatchEventsTimeline(
                events: match.matchEventDetailsList ?? const [],
                canAddEvent: true,
                canReorderEvents: true,
                onAddEvent: widget.onAddEvent,
                onDeleteEvent: widget.onDeleteEvent,
                onReorderEvents: widget.onReorderEvents,
                opponentName: match.opponentName(team.me.teamDetails?.title),
                showFullTime: false,
                showTitle: false,
              ),
            ],
          ),
      ],
    );
  }
}
