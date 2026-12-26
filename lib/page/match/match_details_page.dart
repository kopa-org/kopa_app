import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/card/player_positions_card.dart';
import 'package:kopa/component/dialog/lineup_visibility_confirmation_dialog.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/cubits/match_polls_cubit.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/sms_composer.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/match/add_match_event_modal.dart';
import 'package:kopa/page/match/add_external_player_dialog.dart';
import 'package:kopa/page/match/lineup_editor_page.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/page/match/post_match_details_page.dart';
import 'package:kopa/page/match_polls/create_match_poll_page.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/state/user_votes_state.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';
import 'package:kopa/template/match_detail_template.dart';
import 'package:kopa/component/card/match_hero_card.dart';
import 'package:kopa/component/info_row/info_row.dart';
import 'package:kopa/component/match/match_events_timeline.dart';
import 'package:kopa/component/match/match_rsvp_card.dart';
import 'package:kopa/component/match/match_tasks_section.dart';
import 'package:kopa/component/match/match_actions_menu.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class MatchDetailsPage extends StatefulWidget {
  final int matchId;
  final MatchDetails? initialMatch;
  final String? heroTag;
  final bool showBottomNavigationBar;
  final Future<MatchDetails> Function(int) loadMatch;
  final Future<List<UserDetails>> Function() loadSquad;

  /// The tab the page opens on.
  final MatchDetailSegment initialSegment;

  const MatchDetailsPage({
    super.key,
    required this.matchId,
    this.initialMatch,
    this.heroTag,
    this.showBottomNavigationBar = true,
    this.initialSegment = MatchDetailSegment.overview,
    this.loadMatch = MatchRepository.getMatch,
    this.loadSquad = UsersRepository.getSquad,
  });

  @override
  State<MatchDetailsPage> createState() => _MatchDetailsPageState();
}

class _MatchDetailsPageState extends State<MatchDetailsPage> {
  Map<String, dynamic>? _matchAndSquadData;
  Object? _loadError;
  UserDetails? _currentUser;
  Object? _currentUserError;
  final Set<int> _savingAttendanceSelectionIds = {};

  /// Players the leader is picking or unpicking right now (squad selection).
  final Set<int> _savingSquadPickUserIds = {};
  bool _isApprovingAllAttendances = false;
  bool _isUpdatingRegistration = false;
  bool _isUpdatingLineupVisibility = false;
  bool _isAddingExternalPlayer = false;
  int? _homeGoals;
  int? _awayGoals;
  late MatchDetailSegment _selectedSegment = widget.initialSegment;

  @override
  void initState() {
    super.initState();
    AppAnalytics.logScreenView('match_details');
    AppAnalytics.logEvent('match_opened');
    final user = context.read<AuthCubit>().state.user;
    if (user == null) {
      _currentUserError =
          Exception('Ingen bruger fundet. Log venligst ind igen.');
    } else {
      _currentUser = user;
    }
    _loadMatchAndSquad();
  }

  Future<void> _loadMatchAndSquad() async {
    try {
      final data = await _fetchMatchAndSquad();
      if (!mounted) return;
      setState(() {
        _matchAndSquadData = data;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
      });
    }
  }

  void _retryLoad() {
    setState(() => _loadError = null);
    _loadMatchAndSquad();
  }

  Future<Map<String, dynamic>> _fetchMatchAndSquad() async {
    final (matchDetails, squad) = await (
      widget.loadMatch(widget.matchId),
      widget.loadSquad(),
    ).wait;
    return {
      'squad': squad,
      'matchDetails': matchDetails,
    };
  }

  Future<void> _refreshMatchAndSquad() async {
    final data = await _fetchMatchAndSquad();
    if (!mounted) return;
    setState(() {
      _matchAndSquadData = data;
      _loadError = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null || _currentUserError != null) {
      // A page of its own, so there is a way back as well as "try again".
      return PageScaffold(
        title: '',
        showBackButton: true,
        backgroundColor: AppColors.of(context).background,
        body: ErrorMessage(
          message:
              AppLocalizations.of(context)!.uiSomethingWentWrongPleaseTryAgain,
          // Trying again can't help when nobody is signed in.
          onRetry: _currentUserError == null ? _retryLoad : null,
        ),
      );
    }

    final data = _matchAndSquadData;
    // Keep the same layout and hero targets while Home's snapshot is hydrated.
    final matchDetails =
        data?['matchDetails'] as MatchDetails? ?? widget.initialMatch;
    if (matchDetails == null) {
      return const LoadingIndicator();
    }

    final user = _currentUser;
    if (user == null) {
      return Center(child: Text(AppLocalizations.of(context)!.uiNoUserFound));
    }

    final l10n = AppLocalizations.of(context)!;
    final loadedSquad = data?['squad'] as List<UserDetails>?;
    final squad = loadedSquad ?? const <UserDetails>[];
    final attendanceList = data == null
        ? const <Widget>[LoadingIndicator()]
        : _buildAttendanceList(matchDetails, squad, user);
    final hasBeenPlayed = matchDetails.hasMatchBeenPlayed;
    final isTraining = matchDetails.isTraining;
    final hasKickedOff =
        !isTraining && !matchDetails.date.isAfter(DateTime.now());
    final canRsvp = isTraining || user.playsMatches;
    final rsvpState = matchRsvpStatusFor(matchDetails, user.id);
    final coachPicks = matchDetails.coachPicksTeam;
    // "7 tilmeldte", or "7 udtaget" when the coach picks the team.
    final attendanceSummary =
        _attendanceSummary(matchDetails, loadedSquad, user);
    final attendanceSegmentLabel = attendanceSummary ?? l10n.matchSquadTabLabel;
    final infoRows =
        _buildPracticalInfoRows(matchDetails, user, attendanceSummary);
    final opponentName = matchDetails.opponentName(user.teamDetails?.title);
    final bottomNavigationBar = widget.showBottomNavigationBar
        ? _buildMatchDetailsBottomNavigationBar(context)
        : null;

    final heroCard = MatchHeroCard(
      match: matchDetails,
      ownTeamName: user.teamDetails?.title,
      ownTeamLogoDesign: user.teamDetails?.logoDesign,
      heroTag: widget.heroTag,
      animateCard: widget.heroTag != null,
      darkHeader: !isTraining,
      onTap: matchDetails.canSetFinalScore(user)
          ? () => setMatchScore(matchDetails)
          : null,
    );
    final tasksSection = isTraining
        ? null
        : MatchTasksSection(
            key: ValueKey('match-tasks-${matchDetails.id}'),
            matchId: matchDetails.id,
            currentUserId: user.id,
            canManage: user.canManageTeam,
          );
    final actionsMenu = MatchActionsMenu(
      isTraining: isTraining,
      hasFinalScore: matchDetails.hasFinalScore,
      onResult: isTraining ? null : () => setMatchScore(matchDetails),
      onDelete: () => _deleteMatch(matchDetails),
    );
    final headerAction = actionsMenu;

    final lineupCard = !isTraining
        ? PlayerPositionsCard(
            playerCount: _teamPlayerCount(matchDetails, user),
            formation: matchDetails.formation,
            players: _lineupPlayers(matchDetails),
            // An attendee without a saved slot starts on the bench. Passing
            // the empty slot list also prevents the card's formation-based
            // fallback from turning new registrations into starters.
            positionedPlayers: _lineupPositionedPlayers(matchDetails, user),
            preservePlayerOrder: true,
            onEditFormation: data != null
                ? () => _openLineupEditor(matchDetails, user)
                : null,
            onToggleVisibility: data != null
                ? () => _toggleLineupVisibility(matchDetails)
                : null,
            isVisibleToPlayers: matchDetails.lineupVisible,
            isWaitingForLineup: false,
            isUpdatingVisibility: _isUpdatingLineupVisibility,
            showTitle: false,
          )
        : null;

    if (hasBeenPlayed && !isTraining) {
      return PostMatchDetailsPage(
        match: matchDetails,
        user: user,
        heroCard: heroCard,
        headerAction: headerAction,
        attendanceList: attendanceList,
        onRefresh: _refreshMatchAndSquad,
        onAddEvent: () => addMatchEvent(user),
        onCreateMatchPoll: () => _openCreateMatchPoll(matchDetails, squad),
        onEditMatchPoll: () => _openEditMatchPoll(matchDetails, squad),
        onDeleteEvent: _deleteMatchEvent,
        onReorderEvents: _reorderMatchEvents,
        selectedSegment: _selectedSegment,
        onSegmentChanged: _selectSegment,
        bottomNavigationBar: bottomNavigationBar,
        useParentBottomNavigationBar: !widget.showBottomNavigationBar,
        playerPositions: lineupCard,
        infoRows: infoRows,
        tasksSection: tasksSection,
        attendanceSegmentLabel: attendanceSegmentLabel,
        timelineLabel: l10n.matchEventTimelineTitle,
      );
    }

    return MatchDetailTemplate(
      pageTitle:
          isTraining ? l10n.eventDetailsTraining : l10n.eventDetailsMatch,
      onRefresh: _refreshMatchAndSquad,
      useDarkMatchHeader: !isTraining,
      useTrainingHeader: isTraining,
      selectedSegment: _selectedSegment,
      onSegmentChanged: _selectSegment,
      heroCard: heroCard,
      heroLabelLines: MatchHeroCard.teamLabelLines(context, matchDetails),
      headerAction: headerAction,
      usePrematchLayout: true,
      attendanceHeaderInBody: true,
      // A leader who does not play is not asked whether they can come.
      attendanceHeader: !canRsvp
          ? null
          : MatchRsvpCard(
              status: rsvpState,
              isTraining: isTraining,
              isSaving: _isUpdatingRegistration,
              onAccept: () => _registerForMatch(matchDetails),
              onDecline: () => _unregisterFromMatch(matchDetails),
              coachPicks: coachPicks,
            ),
      bottomNavigationBar: bottomNavigationBar,
      useParentBottomNavigationBar: !widget.showBottomNavigationBar,
      overviewTitle: AppLocalizations.of(context)!.uiPracticalInformation,
      attendanceTitle: AppLocalizations.of(context)!.uiRegisteredPlayers,
      attendanceSegmentLabel: attendanceSegmentLabel,
      timelineTitle: l10n.matchEventTimelineTitle,
      timelineSegmentLabel: l10n.matchEventTimelineTitle,
      // Nothing has happened before kickoff, so the tab stays away until
      // then.
      showTimelineSegment: hasKickedOff,
      timelineItems: hasKickedOff
          ? [
              MatchEventsTimeline(
                events: matchDetails.matchEventDetailsList ?? const [],
                canAddEvent: true,
                canReorderEvents: true,
                onAddEvent: () => addMatchEvent(user),
                onDeleteEvent: _deleteMatchEvent,
                onReorderEvents: _reorderMatchEvents,
                opponentName: opponentName,
                showFullTime: false,
                showTitle: false,
              )
            ]
          : const [],
      infoRows: infoRows,
      overviewWidgets: [if (tasksSection != null) tasksSection],
      votingModule: null,
      playerPositions: lineupCard,
      attendanceList: attendanceList,
      ratingsSection: isTraining ? null : _buildRatingsSection(matchDetails),
    );
  }

  void _selectSegment(MatchDetailSegment segment) {
    AppAnalytics.logEvent(
      'match_details_segment_selected',
      parameters: {'segment': segment.name},
    );
    setState(() {
      _selectedSegment = segment;
    });
  }

  Widget _buildMatchDetailsBottomNavigationBar(BuildContext context) {
    final featureFlags = context.read<AppFeatureFlags>();

    return AppRouter.mainNavigationBar(
      featureFlags: featureFlags,
      selectedIndex: 1,
      onTabSelected: (index) => _navigateToMainTab(
        context,
        AppRouter.mainTabPathAt(featureFlags, index),
      ),
    );
  }

  void _navigateToMainTab(BuildContext context, String location) {
    final router = GoRouter.of(context);
    final wasOpenedFromAnotherPage = widget.initialMatch != null;

    router.go(location);
    if (wasOpenedFromAnotherPage &&
        Navigator.of(context, rootNavigator: true).canPop()) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _openCreateMatchPoll(
    MatchDetails match,
    List<UserDetails> squad,
  ) async {
    final result = await Navigator.of(context).push<MatchPollDetails>(
      createMatchPollPageRoute<MatchPollDetails>(
        child: BlocProvider(
          create: (_) => MatchPollsCubit()
            ..setData(
              squad: squad,
              matches: [match],
              matchPolls: [
                if (match.matchPollDetails != null) match.matchPollDetails!,
              ],
            ),
          child: ChangeNotifierProvider(
            create: (_) => UserVotesState(),
            child: const CreateMatchPollPage(),
          ),
        ),
      ),
    );

    if (result != null) {
      AppAnalytics.logEvent('match_details_motm_created');
      await _refreshMatchAndSquad();
    }
  }

  Future<void> _openEditMatchPoll(
    MatchDetails match,
    List<UserDetails> squad,
  ) async {
    final poll = match.matchPollDetails;
    if (poll == null) return;

    final initialVotes = poll.matchPollUserVotesDetails
        .where((vote) => vote.numberOfVotes > 0)
        .map(
          (vote) => UserVote(
            userId: vote.userId,
            externalPlayerId: vote.externalPlayerId,
            votes: vote.numberOfVotes,
          ),
        )
        .toList();

    final result = await Navigator.of(context).push<MatchPollDetails>(
      createMatchPollPageRoute<MatchPollDetails>(
        child: BlocProvider(
          create: (_) => MatchPollsCubit()
            ..setData(
              squad: squad,
              matches: [match],
              matchPolls: [poll],
            ),
          child: ChangeNotifierProvider(
            create: (_) => UserVotesState(initialVotes: initialVotes),
            child: CreateMatchPollPage(initialPoll: poll),
          ),
        ),
      ),
    );

    if (result != null) {
      AppAnalytics.logEvent('match_details_motm_updated');
      await _refreshMatchAndSquad();
    }
  }

  List<Widget> _buildPracticalInfoRows(
    MatchDetails matchDetails,
    UserDetails user,
    String? attendanceSummary,
  ) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final l10n = AppLocalizations.of(context)!;
    final coachPicks = matchDetails.coachPicksTeam;
    final rows = <Widget>[
      InfoRow(
        icon: CupertinoIcons.calendar,
        title: AppLocalizations.of(context)!.uiDate,
        value: DateHelper.getFormattedLongDate(matchDetails.date),
      ),
      InfoRow(
        icon: CupertinoIcons.time,
        title: AppLocalizations.of(context)!.uiTime,
        value: DateHelper.getFormattedTime(matchDetails.date),
      ),
      InfoRow(
        icon: CupertinoIcons.location_solid,
        title: AppLocalizations.of(context)!.uiLocation,
        trailing: _LocationMapsLink(
          location: matchDetails.location,
          onPressed: () => _openNavigation(matchDetails),
        ),
      ),
      InfoRow(
        icon: CupertinoIcons.clock,
        title: AppLocalizations.of(context)!.uiCountdown,
        value: _countdownLabel(matchDetails),
      ),
      InfoRow(
        icon: CupertinoIcons.person_2,
        // Only "sign-ups" when players sign themselves up.
        title: coachPicks ? l10n.matchSquadTabLabel : l10n.uiRegistrations,
        value: attendanceSummary ?? '-',
      ),
    ];

    if (matchDetails.isTraining &&
        (matchDetails.category?.trim().isNotEmpty ?? false)) {
      rows.insert(
        2,
        InfoRow(
          icon: CupertinoIcons.tag,
          title: l10n.eventTrainingCategory,
          value: matchDetails.category!.trim(),
        ),
      );
    }

    if (!matchDetails.isTraining) {
      rows.insert(
        2,
        InfoRow(
          icon: CupertinoIcons.alarm,
          title: AppLocalizations.of(context)!.uiMeetingTime,
          value: DateHelper.getFormattedTime(matchDetails.meetingTime),
        ),
      );
      // A leader who does not play has no status of their own.
      if (user.playsMatches) {
        final status = matchRsvpStatusFor(matchDetails, user.id);
        final waitlist = _waitlistLabel(matchDetails, user.id);
        rows.add(
          InfoRow(
            icon: CupertinoIcons.checkmark_seal,
            title: l10n.matchInfoYourStatus,
            value: waitlist ?? status.shortLabel(l10n, coachPicks: coachPicks),
            valueColor: waitlist != null
                ? colors.warningForeground
                : switch (status) {
                    MatchRsvpStatus.attending => colors.successForeground,
                    MatchRsvpStatus.declined => colors.errorForeground,
                    _ => colors.warningForeground,
                  },
          ),
        );
      }
    }

    if (matchDetails.notes != null && matchDetails.notes!.isNotEmpty) {
      rows.add(
        InfoRow(
          icon: CupertinoIcons.pencil,
          title: AppLocalizations.of(context)!.uiNotes,
          value: matchDetails.notes!,
        ),
      );
    }

    return rows;
  }

  String? _waitlistLabel(MatchDetails match, int? userId) {
    if (userId == null) return null;
    final position = match.waitlistPosition(userId);
    if (position == null) return null;
    return AppLocalizations.of(context)!.matchWaitlistPosition(position);
  }

  /// How many are in, in the words of the team's sign-up mode: "7
  /// tilmeldte" when players sign themselves up, "7 udtaget" or "9 til
  /// rådighed" when the coach picks the team. Null while the squad is still
  /// loading and the number would be a guess.
  String? _attendanceSummary(
    MatchDetails match,
    List<UserDetails>? squad,
    UserDetails user,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final external = match.externalPlayerDetailsList?.length ?? 0;
    final attending = match.attendingAttendanceDetails;

    if (!match.coachPicksTeam) {
      return l10n.matchRsvpAttendeeCount(
        squad == null ? match.registeredCount : attending.length + external,
      );
    }
    if (squad == null) return null;

    final selected = attending.where((a) => a.isSelected == true).length;
    if (selected > 0 && _selectionVisible(match, user)) {
      return l10n.matchSelectedCount(selected + external);
    }

    final available = match.usesSquadSelection
        ? _squadMembersNotWithdrawn(match, squad).length
        : attending.where((a) => a.isSelected == null).length;
    return l10n.matchAvailableCount(available);
  }

  /// With "Træneren udtager" players only see who is picked once the lineup
  /// is shown.
  bool _selectionVisible(MatchDetails match, UserDetails user) =>
      !match.usesSquadSelection || user.canManageTeam || match.lineupVisible;

  List<UserDetails> _squadMembersNotWithdrawn(
    MatchDetails match,
    List<UserDetails> squad,
  ) {
    final withdrawnIds = {
      for (final a in match.declinedAttendanceDetails) a.userDetails.id,
    };
    return squad
        .where((member) =>
            member.playsMatches && !withdrawnIds.contains(member.id))
        .toList();
  }

  /// The players behind each status, one status per chip, with the names
  /// shown straight away. What the statuses are follows the team's sign-up
  /// mode.
  List<Widget> _buildAttendanceList(
      MatchDetails match, List<UserDetails> squad, UserDetails user) {
    if (match.usesSquadSelection) {
      return _buildSquadSelectionList(match, squad, user);
    }
    if (match.usesTeamLeaderSelection) {
      return _buildLeaderSelectionList(match, squad, user);
    }
    return _buildSignupList(match, squad);
  }

  /// Adds a loan player. It sits above the list of players who are playing,
  /// where it is seen without scrolling. Trainings have no loan players.
  Widget? _addExternalPlayerAction(MatchDetails match) => match.isTraining
      ? null
      : _AddExternalPlayerButton(
          isBusy: _isAddingExternalPlayer,
          onPressed: () => _addExternalPlayer(match),
        );

  /// Loan players are in the match as soon as they are added, so they are
  /// listed with the players who are playing.
  List<Widget> _externalPlayerRows(MatchDetails match) {
    final l10n = AppLocalizations.of(context)!;
    return [
      for (final player
          in match.externalPlayerDetailsList ?? const <ExternalPlayerDetails>[])
        _AttendanceRow(
          key: ValueKey('external-player-${player.id}'),
          name: player.name,
          subtitle: l10n.externalPlayerTag,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (player.phone != null)
                IconButton(
                  key: ValueKey('sms-external-player-${player.id}'),
                  tooltip: l10n.externalPlayerSendSms,
                  icon: const Icon(CupertinoIcons.chat_bubble_text),
                  onPressed: () => _sendSms(match, player.name, player.phone!),
                ),
              IconButton(
                key: ValueKey('delete-external-player-${player.id}'),
                tooltip: l10n.externalPlayerDelete,
                icon: const Icon(CupertinoIcons.delete),
                onPressed: () => _deleteExternalPlayer(player.id),
              ),
            ],
          ),
        ),
    ];
  }

  _AttendanceMenuTab _noResponseTab(List<UserDetails> noRsvp) =>
      _AttendanceMenuTab(
        id: 'no-response',
        label: AppLocalizations.of(context)!.uiNoResponse,
        count: noRsvp.length,
        children: [
          for (final member in noRsvp)
            _AttendanceRow(
              key: ValueKey('attendance-player-${member.id}'),
              name: member.name,
            ),
        ],
      );

  _AttendanceMenuTab _declinedTab(List<EventAttendanceDetails> declined) =>
      _AttendanceMenuTab(
        id: 'declined',
        label: AppLocalizations.of(context)!.uiDeclined,
        count: declined.length,
        children: [
          for (final attendance in declined)
            _AttendanceRow(
              key: ValueKey('attendance-player-${attendance.userDetails.id}'),
              name: attendance.userDetails.name,
            ),
        ],
      );

  /// "Først til mølle": players sign themselves up and are in.
  List<Widget> _buildSignupList(MatchDetails match, List<UserDetails> squad) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final attending = match.attendingAttendanceDetails;
    final external = match.externalPlayerDetailsList ?? const [];

    return [
      _AttendanceMenu(
        key: const ValueKey('attendance-menu'),
        addPlayerAction: _addExternalPlayerAction(match),
        tabs: [
          _AttendanceMenuTab(
            id: 'attending',
            label: l10n.matchDetailsRsvpRegistered,
            count: attending.length + external.length,
            showsAddPlayer: true,
            children: [
              for (final attendance in attending)
                _AttendanceRow(
                  key: ValueKey(
                      'attendance-player-${attendance.userDetails.id}'),
                  name: attendance.userDetails.name,
                  subtitle: _waitlistLabel(match, attendance.userDetails.id) ??
                      (attendance.isSelected == false
                          ? l10n.matchTasksNotSelected
                          : null),
                  subtitleColor: colors.warningForeground,
                ),
              ..._externalPlayerRows(match),
            ],
          ),
          _noResponseTab(_membersWithoutRsvp(match, squad)),
          _declinedTab(match.declinedAttendanceDetails),
        ],
      ),
    ];
  }

  /// "Holdlederen vælger": players say they are available and the leader
  /// selects from them. Everybody sees who is selected, who is still only
  /// available and who was left out; only the leader changes it.
  List<Widget> _buildLeaderSelectionList(
    MatchDetails match,
    List<UserDetails> squad,
    UserDetails user,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final attending = match.attendingAttendanceDetails;
    final selected = attending.where((a) => a.isSelected == true).toList();
    final available = attending.where((a) => a.isSelected == null).toList();
    final notSelected = attending.where((a) => a.isSelected == false).toList();
    final external = match.externalPlayerDetailsList ?? const [];
    final canSelect = user.canManageTeam && !match.hasMatchBeenPlayed;

    Widget? control(EventAttendanceDetails attendance, Widget control) {
      if (!canSelect) return null;
      if (_savingAttendanceSelectionIds.contains(attendance.id)) {
        return const SizedBox(width: 40, height: 40, child: AppSpinner());
      }
      return control;
    }

    Widget row(EventAttendanceDetails attendance, Widget trailing) =>
        _AttendanceRow(
          key: ValueKey('attendance-player-${attendance.userDetails.id}'),
          name: attendance.userDetails.name,
          trailing: control(attendance, trailing),
        );

    return [
      _AttendanceMenu(
        key: const ValueKey('attendance-menu'),
        addPlayerAction: _addExternalPlayerAction(match),
        // Until somebody is selected the list to work from is the one with
        // the available players.
        initialTabId:
            selected.isEmpty && available.isNotEmpty ? 'available' : 'selected',
        tabs: [
          _AttendanceMenuTab(
            id: 'selected',
            label: l10n.matchSquadSelectedStatus,
            count: selected.length + external.length,
            showsAddPlayer: true,
            children: [
              for (final attendance in selected)
                row(
                  attendance,
                  IconButton(
                    key: ValueKey(
                        'attendance-unselect-${attendance.userDetails.id}'),
                    tooltip: l10n.matchSquadUnpick,
                    icon: const Icon(CupertinoIcons.minus_circle),
                    onPressed: () =>
                        _updateAttendanceSelection(match.id, attendance, false),
                  ),
                ),
              ..._externalPlayerRows(match),
            ],
          ),
          _AttendanceMenuTab(
            id: 'available',
            label: l10n.matchSquadAvailableStatus,
            count: available.length,
            showsAddPlayer: true,
            footer: canSelect && available.isNotEmpty
                ? _ApproveAllAttendancesButton(
                    isSaving: _isApprovingAllAttendances,
                    onPressed: () =>
                        _approveAllAttendances(match.id, available),
                  )
                : null,
            children: [
              for (final attendance in available)
                row(
                  attendance,
                  _AttendanceSelectionActions(
                    userName: attendance.userDetails.name,
                    onApprove: () =>
                        _updateAttendanceSelection(match.id, attendance, true),
                    onReject: () =>
                        _updateAttendanceSelection(match.id, attendance, false),
                  ),
                ),
            ],
          ),
          // Being left out is the exception, so the chip only shows up when
          // there is somebody in it.
          if (notSelected.isNotEmpty)
            _AttendanceMenuTab(
              id: 'not-selected',
              label: l10n.matchTasksNotSelected,
              count: notSelected.length,
              children: [
                for (final attendance in notSelected)
                  row(
                    attendance,
                    TextButton(
                      key: ValueKey(
                          'attendance-select-${attendance.userDetails.id}'),
                      onPressed: () => _updateAttendanceSelection(
                          match.id, attendance, true),
                      child: Text(l10n.matchSquadPick),
                    ),
                  ),
              ],
            ),
          _noResponseTab(_membersWithoutRsvp(match, squad)),
          _declinedTab(match.declinedAttendanceDetails),
        ],
      ),
    ];
  }

  /// "Træneren udtager": everybody who has not withdrawn is available, and
  /// the leader picks from them. Players only see who is picked once the
  /// lineup is shown, like in the other modes.
  List<Widget> _buildSquadSelectionList(
    MatchDetails match,
    List<UserDetails> squad,
    UserDetails user,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final attendances = match.attendanceDetailsList ?? const [];
    final canPick = user.canManageTeam && !match.hasMatchBeenPlayed;
    final selectionVisible = _selectionVisible(match, user);
    final picked = selectionVisible
        ? attendances
            .where((a) => a.isAttending && a.isSelected == true)
            .map((a) => a.userDetails)
            .toList()
        : <UserDetails>[];
    final pickedIds = {for (final player in picked) player.id};
    final available = _squadMembersNotWithdrawn(match, squad)
        .where((member) => !pickedIds.contains(member.id))
        .toList();
    final external = match.externalPlayerDetailsList ?? const [];

    Widget row(UserDetails player, {required bool isPicked}) {
      final saving = _savingSquadPickUserIds.contains(player.id);
      return _AttendanceRow(
        key: ValueKey('squad-player-${player.id}'),
        name: player.name,
        trailing: !canPick
            ? null
            : saving
                ? const SizedBox(width: 40, height: 40, child: AppSpinner())
                : isPicked
                    ? IconButton(
                        key: ValueKey('squad-unpick-${player.id}'),
                        tooltip: l10n.matchSquadUnpick,
                        onPressed: () =>
                            _pickFromSquad(match.id, player.id, false),
                        icon: const Icon(CupertinoIcons.minus_circle),
                      )
                    : TextButton(
                        key: ValueKey('squad-pick-${player.id}'),
                        onPressed: () =>
                            _pickFromSquad(match.id, player.id, true),
                        child: Text(l10n.matchSquadPick),
                      ),
      );
    }

    return [
      _AttendanceMenu(
        key: const ValueKey('attendance-menu'),
        addPlayerAction: _addExternalPlayerAction(match),
        initialTabId: picked.isEmpty ? 'available' : 'selected',
        tabs: [
          if (selectionVisible)
            _AttendanceMenuTab(
              id: 'selected',
              label: l10n.matchSquadSelectedStatus,
              count: picked.length + external.length,
              showsAddPlayer: true,
              emptyMessage: l10n.matchSquadNoneSelected,
              children: [
                for (final player in picked) row(player, isPicked: true),
                ..._externalPlayerRows(match),
              ],
            ),
          _AttendanceMenuTab(
            id: 'available',
            label: l10n.matchSquadAvailableStatus,
            count: available.length + (selectionVisible ? 0 : external.length),
            showsAddPlayer: true,
            children: [
              for (final player in available) row(player, isPicked: false),
              // Until the picked players are shown, loan players have no
              // other list to be in.
              if (!selectionVisible) ..._externalPlayerRows(match),
            ],
          ),
          _declinedTab(match.declinedAttendanceDetails),
        ],
      ),
    ];
  }

  Future<void> _pickFromSquad(int matchId, int userId, bool pick) async {
    if (_savingSquadPickUserIds.contains(userId)) return;
    setState(() => _savingSquadPickUserIds.add(userId));
    try {
      await MatchRepository.updateAttendanceSelection(matchId, userId, pick);
      AppAnalytics.logEvent(
        'match_squad_pick_updated',
        parameters: {'is_selected': pick},
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.matchSquadSelectFailed);
      }
    } finally {
      if (mounted) setState(() => _savingSquadPickUserIds.remove(userId));
    }
  }

  List<UserDetails> _membersWithoutRsvp(
    MatchDetails match,
    List<UserDetails> squad,
  ) {
    final attendanceUserIds = (match.attendanceDetailsList ?? [])
        .map((attendance) => attendance.userDetails.id)
        .toSet();

    // A leader who does not play matches is not expected to answer.
    return squad
        .where((member) =>
            !attendanceUserIds.contains(member.id) &&
            (member.playsMatches || match.isTraining))
        .toList();
  }

  Future<void> _updateAttendanceSelection(
    int matchId,
    EventAttendanceDetails attendance,
    bool isSelected,
  ) async {
    if (_savingAttendanceSelectionIds.contains(attendance.id)) return;

    setState(() {
      _savingAttendanceSelectionIds.add(attendance.id);
    });

    try {
      await MatchRepository.updateAttendanceSelection(
        matchId,
        attendance.userDetails.id,
        isSelected,
      );
      AppAnalytics.logEvent(
        'match_attendance_selection_updated',
        parameters: {'is_selected': isSelected},
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.uiCouldNotUpdateTheApprovalTry);
      }
    } finally {
      if (mounted) {
        setState(() {
          _savingAttendanceSelectionIds.remove(attendance.id);
        });
      }
    }
  }

  Future<void> _approveAllAttendances(
    int matchId,
    List<EventAttendanceDetails> pending,
  ) async {
    if (_isApprovingAllAttendances) return;

    setState(() {
      _isApprovingAllAttendances = true;
      _savingAttendanceSelectionIds.addAll(pending.map((a) => a.id));
    });

    try {
      for (final attendance in pending) {
        await MatchRepository.updateAttendanceSelection(
          matchId,
          attendance.userDetails.id,
          true,
        );
      }
      AppAnalytics.logEvent(
        'match_attendance_selection_all_approved',
        parameters: {'count': pending.length},
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context).show(
          AppLocalizations.of(context)!.uiCouldNotApproveEveryoneTryAgain,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isApprovingAllAttendances = false;
          _savingAttendanceSelectionIds.removeAll(pending.map((a) => a.id));
        });
      }
    }
  }

  int _teamPlayerCount(MatchDetails match, UserDetails user) {
    final count = match.teamPlayerCount;
    if (count == 7 || count == 11) return count;

    final userTeamCount = user.teamDetails?.playerCount ?? 7;
    return userTeamCount == 11 ? 11 : 7;
  }

  List<MatchPlayer> _lineupPlayers(MatchDetails match) {
    final attendances = match.attendanceDetailsList ?? [];
    final selected = attendances
        .where((attendance) =>
            attendance.isAttending &&
            (attendance.isSelected == true || attendance.lineupSlot != null))
        .toList()
      ..sort(_compareLineupAttendance);

    final selectedUsers =
        selected.map((attendance) => MatchPlayer.user(attendance.userDetails));
    final externalPlayers =
        (match.externalPlayerDetailsList ?? const []).map(MatchPlayer.external);

    if (selectedUsers.isNotEmpty) {
      return [...selectedUsers, ...externalPlayers];
    }

    return [
      ...attendances
          .where((attendance) => attendance.isAttending)
          .map((attendance) => MatchPlayer.user(attendance.userDetails)),
      ...externalPlayers,
    ];
  }

  List<MatchPlayer?> _lineupPositionedPlayers(
    MatchDetails match,
    UserDetails user,
  ) {
    final formation = PlayerFormation.fromString(
      match.formation,
      playerCount: _teamPlayerCount(match, user),
    );
    final positioned = List<MatchPlayer?>.filled(formation.slots.length, null);

    for (final attendance in match.attendanceDetailsList ?? []) {
      final slot = attendance.lineupSlot;
      if (!attendance.isAttending ||
          slot == null ||
          slot < 0 ||
          slot >= positioned.length) {
        continue;
      }

      positioned[slot] = MatchPlayer.user(attendance.userDetails);
    }

    for (final externalPlayer in match.externalPlayerDetailsList ?? const []) {
      final slot = externalPlayer.lineupSlot;
      if (slot != null && slot >= 0 && slot < positioned.length) {
        positioned[slot] = MatchPlayer.external(externalPlayer);
      }
    }

    return positioned;
  }

  int _compareLineupAttendance(
    EventAttendanceDetails first,
    EventAttendanceDetails second,
  ) {
    final firstSlot = first.lineupSlot;
    final secondSlot = second.lineupSlot;
    if (firstSlot != null && secondSlot != null) {
      return firstSlot.compareTo(secondSlot);
    }
    if (firstSlot != null) return -1;
    if (secondSlot != null) return 1;
    return first.createdAt.compareTo(second.createdAt);
  }

  Future<void> _openLineupEditor(MatchDetails match, UserDetails user) async {
    final updatedMatch = await Navigator.of(context).push<MatchDetails>(
      MaterialPageRoute(
        builder: (context) => LineupEditorPage(
          match: match,
          playerCount: _teamPlayerCount(match, user),
        ),
      ),
    );

    if (updatedMatch != null && mounted) {
      AppAnalytics.logEvent('match_lineup_updated');
      setState(() {
        _matchAndSquadData = {
          ...?_matchAndSquadData,
          'matchDetails': updatedMatch,
        };
        _loadError = null;
      });
    }
  }

  Future<void> _toggleLineupVisibility(MatchDetails match) async {
    if (_isUpdatingLineupVisibility) return;

    if (!match.lineupVisible) {
      final shouldReveal = await showAdaptiveDialog<bool>(
            context: context,
            builder: (_) => const LineupVisibilityConfirmationDialog(),
          ) ??
          false;
      if (!shouldReveal || !mounted) return;
    }

    setState(() {
      _isUpdatingLineupVisibility = true;
    });

    try {
      final updatedMatch = await MatchRepository.updateMatchLineupVisibility(
        match.id,
        !match.lineupVisible,
      );
      AppAnalytics.logEvent(
        'match_lineup_visibility_updated',
        parameters: {'lineup_visible': updatedMatch.lineupVisible},
      );
      if (!mounted) return;
      setState(() {
        _matchAndSquadData = {
          ...?_matchAndSquadData,
          'matchDetails': updatedMatch,
        };
        _loadError = null;
      });
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context).show(
            AppLocalizations.of(context)!.uiCouldNotChangeTheVisibilityTry);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingLineupVisibility = false;
        });
      }
    }
  }

  Future<void> _addExternalPlayer(MatchDetails match) async {
    if (_isAddingExternalPlayer) return;

    final draft = await showAddExternalPlayerDialog(
      context,
      addedSavedPlayerIds: {
        for (final player in match.externalPlayerDetailsList ??
            const <ExternalPlayerDetails>[])
          if (player.savedPlayerId != null) player.savedPlayerId!,
      },
    );
    if (!mounted || draft == null) return;

    setState(() => _isAddingExternalPlayer = true);
    String? phone;
    try {
      final player = await MatchRepository.createExternalPlayer(
        match.id,
        draft.name,
        phone: draft.phone,
      );
      phone = player.phone ?? draft.phone;
      AppAnalytics.logEvent(
        'match_external_player_added',
        parameters: {'has_phone': phone != null},
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.externalPlayerAddFailed);
      }
      return;
    } finally {
      if (mounted) setState(() => _isAddingExternalPlayer = false);
    }

    if (mounted && phone != null) await _offerSms(match, draft.name, phone);
  }

  /// Asks whether to text a loan player that they are in the match.
  Future<void> _offerSms(MatchDetails match, String name, String phone) async {
    final l10n = AppLocalizations.of(context)!;
    final send = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: Text(l10n.externalPlayerSmsPromptTitle(_firstName(name))),
        content: Text(l10n.externalPlayerSmsPromptBody),
        actions: [
          AppDialogAction(
            key: const ValueKey('external-player-sms-skip'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.externalPlayerSmsSkip),
          ),
          AppDialogAction(
            key: const ValueKey('external-player-sms-send'),
            isPrimary: true,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.externalPlayerSmsSend),
          ),
        ],
      ),
    );
    if (send == true && mounted) await _sendSms(match, name, phone);
  }

  /// Opens the phone's own messaging app with a message about the match.
  /// The user sends it; Kopa does not send texts itself.
  Future<void> _sendSms(MatchDetails match, String name, String phone) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = AppMessenger.of(context);
    final teamName = _currentUser?.teamDetails?.title;
    final opponent = match.opponentName(teamName);
    final meetingTime = match.meetingTime;
    final body = [
      l10n.externalPlayerSmsBody(
        _firstName(name),
        opponent == null || opponent.trim().isEmpty
            ? l10n.externalPlayerSmsMatch
            : l10n.externalPlayerSmsMatchAgainst(opponent.trim()),
        DateHelper.getFormattedMatchDate(match.date).toLowerCase(),
        DateHelper.getFormattedTime(match.date),
        match.location,
      ),
      if (meetingTime != null)
        l10n.externalPlayerSmsMeeting(DateHelper.getFormattedTime(meetingTime)),
      if (teamName != null && teamName.trim().isNotEmpty)
        l10n.externalPlayerSmsSignature(teamName.trim()),
    ].join(' ');

    AppAnalytics.logEvent('match_external_player_sms_opened');
    final opened = await openSmsComposer(phone: phone, body: body);
    if (!opened) messenger.show(l10n.externalPlayerSmsFailed);
  }

  static String _firstName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? name : parts.first;
  }

  Future<void> _registerForMatch(MatchDetails match) async {
    if (_isUpdatingRegistration) return;

    setState(() {
      _isUpdatingRegistration = true;
    });

    try {
      await MatchRepository.registerForMatch(match.id);
      AppAnalytics.logEvent(
        match.isTraining ? 'training_registered' : 'match_registered',
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.eventRsvpFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingRegistration = false;
        });
      }
    }
  }

  Future<void> _unregisterFromMatch(MatchDetails match) async {
    if (_isUpdatingRegistration) return;

    setState(() {
      _isUpdatingRegistration = true;
    });

    try {
      await MatchRepository.unregisterFromMatch(match.id);
      AppAnalytics.logEvent(
        match.isTraining ? 'training_unregistered' : 'match_unregistered',
      );
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      if (mounted) {
        AppMessenger.of(context)
            .show(AppLocalizations.of(context)!.eventRsvpFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingRegistration = false;
        });
      }
    }
  }

  Widget? _buildRatingsSection(MatchDetails match) {
    final ratings = match.playerRatingDetailsList ?? [];
    if (ratings.isEmpty) return null;

    return Column(
      children: ratings
          .map(
            (rating) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      rating.userName,
                      style: Theme.of(context)
                              .extension<AppTextStyles>()
                              ?.bodyBold ??
                          AppTextStyles.light.bodyBold,
                    ),
                  ),
                  Text(
                    '${rating.averageRating.toStringAsFixed(1)} (${rating.voteCount})',
                    style: Theme.of(context).extension<AppTextStyles>()?.body ??
                        AppTextStyles.light.body,
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Future<void> setMatchScore(MatchDetails match) async {
    final score = await showMatchScoreSheet(
      context: context,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      homeScore: match.homeTeamScore ?? _homeGoals,
      awayScore: match.awayTeamScore ?? _awayGoals,
      onSave: (home, away) =>
          MatchRepository.updateMatchScore(match.id, home, away),
    );
    if (score == null || !mounted) return;
    AppAnalytics.logEvent('match_score_updated');
    setState(() {
      _homeGoals = score.$1;
      _awayGoals = score.$2;
    });
    await _refreshMatchAndSquad();
  }

  Future<bool> _confirmDeletion(String title) async {
    final l10n = AppLocalizations.of(context)!;
    return await showAdaptiveDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog.adaptive(
            title: Text(title),
            content: Text(l10n.matchDeleteConfirmation),
            actions: [
              AppDialogAction(
                child: Text(l10n.commonCancel),
                onPressed: () => Navigator.of(dialogContext).pop(false),
              ),
              AppDialogAction(
                isDestructiveAction: true,
                child: Text(l10n.commonDelete),
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _showDeletionError(String message) async {
    if (!mounted) return;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        content: Text(message),
        actions: [
          AppDialogAction(
            child: Text(AppLocalizations.of(context)!.commonOk),
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMatch(MatchDetails match) async {
    final l10n = AppLocalizations.of(context)!;
    final title =
        match.isTraining ? l10n.eventDeleteTraining : l10n.matchDelete;
    if (!await _confirmDeletion(title)) return;
    if (!mounted) return;
    try {
      await MatchRepository.deleteMatch(match.id);
      if (!mounted) return;

      final navigator = Navigator.of(context);
      final hasPopTarget = navigator.canPop();

      if (hasPopTarget) {
        navigator.pop(true);
      } else {
        GoRouter.of(context).go(AppRouter.match);
      }
    } catch (_) {
      await _showDeletionError(l10n.matchDeleteFailed);
    }
  }

  Future<void> _deleteMatchEvent(int id) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await _confirmDeletion(l10n.matchEventDelete)) return;
    if (!mounted) return;
    try {
      await MatchRepository.deleteMatchEvent(id);
      if (mounted) await _refreshMatchAndSquad();
    } catch (_) {
      await _showDeletionError(l10n.matchDeleteFailed);
    }
  }

  Future<void> _reorderMatchEvents(List<int> matchEventIds) async {
    await MatchRepository.reorderMatchEvents(widget.matchId, matchEventIds);
    if (!mounted) return;

    try {
      await _refreshMatchAndSquad();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
    }
  }

  Future<void> _deleteExternalPlayer(int id) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await _confirmDeletion(l10n.externalPlayerDelete)) return;
    if (!mounted) return;
    try {
      await MatchRepository.deleteExternalPlayer(id);
      if (mounted) await _refreshMatchAndSquad();
    } on StateError {
      await _showDeletionError(l10n.externalPlayerDeleteInUse);
    } catch (_) {
      await _showDeletionError(l10n.matchDeleteFailed);
    }
  }

  Future<void> addMatchEvent(UserDetails currentUserData) async {
    try {
      final data = _matchAndSquadData ?? await _fetchMatchAndSquad();
      if (!mounted) return;

      final squadRaw = data['squad'];
      if (squadRaw == null || squadRaw is! List) {
        throw Exception('Squad data is missing or invalid');
      }
      final squad = List<UserDetails>.from(squadRaw);
      final match = data['matchDetails'] as MatchDetails;
      final players = [
        ...squad.map(MatchPlayer.user),
        ...(match.externalPlayerDetailsList ?? const []).map(
          MatchPlayer.external,
        ),
      ];

      // The players in the match come first in the list: the selected
      // ones, or everybody who signed up when nobody is selected.
      final attending = match.attendingAttendanceDetails;
      final selected = attending.where((a) => a.isSelected == true);
      final matchDayPlayerIds = {
        for (final attendance in selected.isNotEmpty ? selected : attending)
          MatchPlayer.user(attendance.userDetails).stableId,
        for (final player in match.externalPlayerDetailsList ??
            const <ExternalPlayerDetails>[])
          MatchPlayer.external(player).stableId,
      };

      await showAddMatchEventModal(
        context,
        widget.matchId,
        players,
        currentUserData,
        _refreshMatchAndSquad,
        matchDayPlayerIds: matchDayPlayerIds,
        opponentName: match.opponentName(currentUserData.teamDetails?.title),
      );
    } catch (e, stack) {
      CrashReporting.logWebError(e, stack);
    }
  }

  String _countdownLabel(MatchDetails match) {
    final countdown = match.countdown;
    if (countdown.isNegative) {
      return AppLocalizations.of(context)!.uiInProgressOrFinished;
    }

    return AppLocalizations.of(context)!
        .uiDaysHours(countdown.inDays, countdown.inHours % 24);
  }

  Future<void> _openNavigation(MatchDetails match) async {
    final query = Uri.encodeComponent(match.location);
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$query',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _LocationMapsLink extends StatelessWidget {
  final String location;
  final VoidCallback onPressed;

  const _LocationMapsLink({
    required this.location,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return CupertinoButton(
      minimumSize: const Size(0, 28),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              location,
              style: styles.body3.copyWith(
                color: colors.dirt,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            CupertinoIcons.location_north,
            color: colors.dirt,
            size: 16,
          ),
        ],
      ),
    );
  }
}

/// The list of players behind one status, in the same white card as the
/// other sections of the page.
class _AttendanceCard extends StatelessWidget {
  final List<Widget> children;

  const _AttendanceCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(Spacing.borderRadiusLargeIncreased),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 60,
                color: colors.grey4.withValues(alpha: 0.2),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  final String name;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;

  const _AttendanceRow({
    super.key,
    required this.name,
    this.subtitle,
    this.subtitleColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Padding(
      padding: const EdgeInsets.fromLTRB(Spacing.itemGap, 6, Spacing.xs, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            AppAvatar.forName(name, radius: 18),
            const SizedBox(width: Spacing.itemGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styles.bodyBold,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.caption1.copyWith(
                        color: subtitleColor ?? colors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: Spacing.sm),
              trailing!,
            ] else
              const SizedBox(width: Spacing.sm),
          ],
        ),
      ),
    );
  }
}

/// "Tilføj lånespiller", spelled out, right above the list of players.
class _AddExternalPlayerButton extends StatelessWidget {
  final bool isBusy;
  final VoidCallback onPressed;

  const _AddExternalPlayerButton({
    required this.isBusy,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const ValueKey('match-add-external-player'),
        onPressed: isBusy ? null : onPressed,
        icon: isBusy
            ? const SizedBox(
                width: 18, height: 18, child: AppSpinner(radius: 9))
            : const Icon(CupertinoIcons.person_add_solid, size: 18),
        label: Text(AppLocalizations.of(context)!.externalPlayerTitle),
        style: TextButton.styleFrom(
          foregroundColor: colors.successForeground,
          textStyle: styles.bodyBold,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
        ),
      ),
    );
  }
}

class _AttendanceSelectionActions extends StatelessWidget {
  final String userName;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _AttendanceSelectionActions({
    required this.userName,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _AttendanceActionButton(
          icon: CupertinoIcons.xmark,
          color: colors.error,
          backgroundColor: colors.errorSurface,
          semanticLabel: AppLocalizations.of(context)!.uiReject(userName),
          onPressed: onReject,
        ),
        const SizedBox(width: Spacing.sm),
        _AttendanceActionButton(
          icon: CupertinoIcons.checkmark_alt,
          color: colors.primary,
          backgroundColor: colors.successSurface,
          semanticLabel: AppLocalizations.of(context)!.uiApprove(userName),
          onPressed: onApprove,
        ),
      ],
    );
  }
}

class _AttendanceActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final String semanticLabel;
  final VoidCallback onPressed;

  const _AttendanceActionButton({
    required this.icon,
    required this.color,
    required this.backgroundColor,
    required this.semanticLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(32, 32),
        onPressed: onPressed,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
      ),
    );
  }
}

class _ApproveAllAttendancesButton extends StatelessWidget {
  final bool isSaving;
  final VoidCallback onPressed;

  const _ApproveAllAttendancesButton({
    required this.isSaving,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    return Semantics(
      button: true,
      enabled: !isSaving,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        onPressed: isSaving ? null : onPressed,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSaving)
                AppSpinner(color: AppColors.of(context).white)
              else ...[
                Icon(
                  CupertinoIcons.checkmark_alt_circle,
                  size: 18,
                  color: AppColors.of(context).white,
                ),
                const SizedBox(width: Spacing.sm),
                Text(
                  AppLocalizations.of(context)!.matchSelectAll,
                  style: styles.body1.copyWith(
                    color: AppColors.of(context).white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AttendanceMenuTab {
  /// Stable name for the chip's key and for keeping the choice while the
  /// set of chips changes.
  final String id;
  final String label;
  final int count;
  final List<Widget> children;

  /// Shown under the list, e.g. "select everybody".
  final Widget? footer;

  /// Whether this is a list of players who are (or may be) playing, where
  /// adding a loan player belongs.
  final bool showsAddPlayer;
  final String? emptyMessage;

  const _AttendanceMenuTab({
    required this.id,
    required this.label,
    required this.count,
    required this.children,
    this.footer,
    this.showsAddPlayer = false,
    this.emptyMessage,
  });
}

/// One chip per status; the chosen chip's players are listed right below,
/// with nothing to unfold.
class _AttendanceMenu extends StatefulWidget {
  final List<_AttendanceMenuTab> tabs;
  final String? initialTabId;
  final Widget? addPlayerAction;

  const _AttendanceMenu({
    super.key,
    required this.tabs,
    this.initialTabId,
    this.addPlayerAction,
  });

  @override
  State<_AttendanceMenu> createState() => _AttendanceMenuState();
}

class _AttendanceMenuState extends State<_AttendanceMenu> {
  late String? _selectedId = widget.initialTabId;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final tab = widget.tabs.firstWhere(
      (tab) => tab.id == _selectedId,
      orElse: () => widget.tabs.first,
    );
    final addPlayerAction = tab.showsAddPlayer ? widget.addPlayerAction : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (index, item) in widget.tabs.indexed) ...[
                if (index > 0) const SizedBox(width: Spacing.sm),
                ChoiceChip(
                  key: ValueKey('attendance-menu-${item.id}'),
                  label: Text('${item.label} (${item.count})'),
                  selected: item.id == tab.id,
                  showCheckmark: false,
                  selectedColor: colors.black,
                  backgroundColor: colors.white,
                  labelStyle: styles.body3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: item.id == tab.id ? colors.white : colors.black,
                  ),
                  onSelected: (_) => setState(() => _selectedId = item.id),
                ),
              ],
            ],
          ),
        ),
        if (addPlayerAction != null) ...[
          const SizedBox(height: Spacing.xs),
          addPlayerAction,
          const SizedBox(height: Spacing.xs),
        ] else
          const SizedBox(height: Spacing.md),
        if (tab.children.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.md),
            child: Text(
              tab.emptyMessage ?? AppLocalizations.of(context)!.uiNoPlayersHere,
              style: styles.body3.copyWith(color: colors.textSecondary),
            ),
          )
        else
          _AttendanceCard(children: tab.children),
        if (tab.footer != null) ...[
          const SizedBox(height: Spacing.md),
          tab.footer!,
        ],
      ],
    );
  }
}
