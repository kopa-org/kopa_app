import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/dialog/lineup_visibility_confirmation_dialog.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/match/match_actions_menu.dart';
import 'package:kopa/component/match/match_lineup_section.dart';
import 'package:kopa/component/match/match_tasks_section.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/match/match_team_section.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/match_programme_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_type.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/match/add_match_event_modal.dart';
import 'package:kopa/page/match/create_match_page.dart';
import 'package:kopa/page/match/lineup_editor_page.dart';
import 'package:kopa/page/match/loan_player_actions.dart';
import 'package:kopa/page/match/match_dialogs.dart';
import 'package:kopa/page/match/match_poll_actions.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/page/match/pick_team_page.dart';
import 'package:kopa/page/match/post_match_details_page.dart';
import 'package:kopa/page/match/upcoming_match_view.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

/// One match or training. Loads it with the squad and carries out what is
/// done on the page; [UpcomingMatchView] and [PostMatchDetailsPage] show it.
class MatchDetailsPage extends StatefulWidget {
  final int matchId;
  final MatchDetails? initialMatch;
  final bool showBottomNavigationBar;
  final Future<MatchDetails> Function(int) loadMatch;
  final Future<List<UserDetails>> Function() loadSquad;

  /// Where the page opens: at the top, or at who is coming.
  final bool opensAtTeam;

  /// The teams' badges fly here from the card on Home. Only for a match opened
  /// there: Home lives on behind the other tabs, and with the same match open
  /// in two of them the badges would not know which to fly to.
  final bool badgesFlyFromHome;

  const MatchDetailsPage({
    super.key,
    required this.matchId,
    this.initialMatch,
    this.showBottomNavigationBar = true,
    this.opensAtTeam = false,
    this.badgesFlyFromHome = false,
    this.loadMatch = MatchRepository.getMatch,
    this.loadSquad = UsersRepository.getSquad,
  });

  @override
  State<MatchDetailsPage> createState() => _MatchDetailsPageState();
}

class _MatchDetailsPageState extends State<MatchDetailsPage> {
  /// Players who have not answered can be reminded this often.
  static const _nudgePause = Duration(hours: 6);

  /// Home's snapshot until the match itself is there.
  late MatchDetails? _match = widget.initialMatch;
  List<UserDetails>? _squad;
  bool _hasError = false;
  late final UserDetails? _user = context.read<AuthCubit>().state.user;

  bool _isAnswering = false;
  bool _isSavingVisibility = false;
  bool _isAddingLoanPlayer = false;
  DateTime? _nudgedAt;

  bool get _isLoaded => _squad != null;

  @override
  void initState() {
    super.initState();
    AppAnalytics.logScreenView('match_details');
    AppAnalytics.logEvent('match_opened');
    _load();
  }

  Future<void> _load() async {
    try {
      await _refresh();
    } catch (_) {
      if (mounted) setState(() => _hasError = true);
    }
  }

  void _retry() {
    setState(() => _hasError = false);
    _load();
  }

  Future<void> _refresh() async {
    final (match, squad) = await (
      widget.loadMatch(widget.matchId),
      widget.loadSquad(),
    ).wait;
    if (!mounted) return;
    setState(() {
      _match = match;
      _squad = squad;
      _hasError = false;
    });
  }

  @override
  Widget build(BuildContext context) => HeroMode(
        enabled: widget.badgesFlyFromHome &&
            !MediaQuery.disableAnimationsOf(context),
        child: _page(context),
      );

  Widget _page(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = _user;
    if (_hasError || user == null) {
      // A page of its own, so there is a way back as well as "try again".
      return PageScaffold(
        title: '',
        showBackButton: true,
        backgroundColor: AppColors.of(context).background,
        body: ErrorMessage(
          message: l10n.uiSomethingWentWrongPleaseTryAgain,
          // Trying again can't help when nobody is signed in.
          onRetry: user == null ? null : _retry,
        ),
      );
    }

    final match = _match;
    if (match == null) {
      return Scaffold(
        backgroundColor: AppColors.of(context).background,
        body: const Center(child: LoadingIndicator()),
      );
    }

    final team = MatchTeam(match: match, me: user, squad: _squad);
    final bottomNavigationBar =
        widget.showBottomNavigationBar ? _bottomNavigationBar() : null;
    if (match.hasMatchBeenPlayed) {
      return _playedMatch(team, bottomNavigationBar);
    }

    return UpcomingMatchView(
      team: team,
      opensAtTeam: widget.opensAtTeam,
      headerAction: _menu(team),
      teamSection: _teamSection(team),
      isAnswering: _isAnswering,
      bottomNavigationBar: bottomNavigationBar,
      onRefresh: _refresh,
      onOpenMap: () => _openMap(match),
      onAnswer: (isComing) => _answer(match, isComing: isComing),
      onEditLineup: _isLoaded ? () => _editLineup(team) : null,
      onEnterResult: () => _enterResult(match),
      onAddEvent: _addEvent,
      onDeleteEvent: _deleteEvent,
      onReorderEvents: _reorderEvents,
    );
  }

  Widget _playedMatch(MatchTeam team, Widget? bottomNavigationBar) {
    final match = team.match;
    return PostMatchDetailsPage(
      match: match,
      user: team.me,
      headerAction: _menu(team),
      onAddExternalPlayer: () => _addLoanPlayer(match),
      onRefresh: _refresh,
      onAddEvent: _addEvent,
      onCreateMatchPoll: _openMatchPoll,
      onEditMatchPoll: _openMatchPoll,
      onDeleteEvent: _deleteEvent,
      onReorderEvents: _reorderEvents,
      bottomNavigationBar: bottomNavigationBar,
      tasksSection: MatchTasksSection(
        key: ValueKey('match-tasks-${match.id}'),
        matchId: match.id,
        currentUserId: team.me.id,
        canManage: team.isLeader,
        squad: _squad ?? const [],
      ),
    );
  }

  LoanPlayerActions _loanPlayers(MatchDetails match) => LoanPlayerActions(
        match: match,
        teamName: _user?.teamDetails?.title,
        onChanged: _refresh,
      );

  void _addLoanPlayer(MatchDetails match) => _loanPlayers(match).add(
        context,
        onSaving: (isSaving) {
          if (mounted) setState(() => _isAddingLoanPlayer = isSaving);
        },
      );

  Widget _teamSection(MatchTeam team) {
    final match = team.match;
    final nudgedAt = [_nudgedAt, match.signupNudgedAt]
        .nonNulls
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    return MatchTeamSection(
      team: team,
      isLoading: !_isLoaded,
      isNudged:
          nudgedAt != null && DateTime.now().difference(nudgedAt) < _nudgePause,
      onNudge: _nudge,
      onPickTeam: () => _pickTeam(team),
      onShowTeam: () => _toggleVisibility(match),
      isSavingVisibility: _isSavingVisibility,
      isAddingLoanPlayer: _isAddingLoanPlayer,
      onAddLoanPlayer: match.isTraining ? null : () => _addLoanPlayer(match),
      onOpenLoanPlayer: (player) {
        final loanPlayer = match.externalPlayerDetailsList
            ?.where((p) => p.id == player.externalPlayerId)
            .firstOrNull;
        if (loanPlayer != null) _loanPlayers(match).open(context, loanPlayer);
      },
    );
  }

  Widget _menu(MatchTeam team) {
    final l10n = AppLocalizations.of(context)!;
    final match = team.match;
    if (match.isTraining) {
      return MatchActionsMenu(
        isTraining: true,
        onEdit: () => _editTraining(match),
        onDelete: () => _delete(match),
      );
    }

    // A picked team is held back or shown by the leaders only. Showing it is
    // the big button on the team card.
    final canToggle =
        !match.coachPicksTeam || (team.isLeader && match.lineupVisible);
    return MatchActionsMenu(
      isTraining: false,
      hasFinalScore: match.hasFinalScore,
      onEditLineup: _isLoaded ? () => _editLineup(team) : null,
      onToggleVisibility:
          _isLoaded && canToggle ? () => _toggleVisibility(match) : null,
      visibilityLabel: match.coachPicksTeam
          ? l10n.matchMenuHideTeam
          : match.lineupVisible
              ? l10n.matchMenuHideLineup
              : l10n.matchMenuShowLineup,
      onResult: () => _enterResult(match),
      onDelete: () => _delete(match),
    );
  }

  Widget _bottomNavigationBar() {
    final featureFlags = context.read<AppFeatureFlags>();
    return AppRouter.mainNavigationBar(
      featureFlags: featureFlags,
      selectedIndex: 1,
      onTabSelected: (index) => _openMainTab(
        AppRouter.mainTabPathAt(featureFlags, index),
      ),
    );
  }

  void _openMainTab(String location) {
    GoRouter.of(context).go(location);
    final navigator = Navigator.of(context, rootNavigator: true);
    if (widget.initialMatch != null && navigator.canPop()) navigator.pop();
  }

  void _showMessage(String message) {
    if (mounted) AppMessenger.of(context).show(message);
  }

  Future<void> _answer(MatchDetails match, {required bool isComing}) async {
    if (_isAnswering) return;
    final failed = AppLocalizations.of(context)!.eventRsvpFailed;
    setState(() => _isAnswering = true);
    try {
      isComing
          ? await MatchRepository.registerForMatch(match.id)
          : await MatchRepository.unregisterFromMatch(match.id);
      AppAnalytics.logEvent(switch ((match.isTraining, isComing)) {
        (true, true) => 'training_registered',
        (true, false) => 'training_unregistered',
        (false, true) => 'match_registered',
        (false, false) => 'match_unregistered',
      });
      await _reload();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      _showMessage(failed);
    } finally {
      if (mounted) setState(() => _isAnswering = false);
    }
  }

  Future<void> _nudge() async {
    final failed = AppLocalizations.of(context)!.matchTeamNudgeFailed;
    try {
      final result = await MatchRepository.nudgePlayers(widget.matchId);
      if (result.wasSent) AppAnalytics.logEvent('match_players_nudged');
      if (mounted) setState(() => _nudgedAt = result.sentAt);
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      _showMessage(failed);
    }
  }

  Future<void> _pickTeam(MatchTeam team) async {
    final hasChanged = await PickTeamPage.open(context, team);
    if (hasChanged && mounted) await _reload();
  }

  /// After something was saved: the page may be out of date, but what was
  /// done did work, so a failure here must not look like one.
  Future<void> _reload() async {
    try {
      await _refresh();
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
    }
  }

  Future<void> _editLineup(MatchTeam team) async {
    final blocked = MatchLineupSection.blockedReason(
      team,
      AppLocalizations.of(context)!,
    );
    if (blocked != null) return _showMessage(blocked);

    final match = await Navigator.of(context, rootNavigator: true)
        .push<MatchDetails>(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => LineupEditorPage(
        match: team.match,
        playerCount: lineupPlayerCount(team.match, team.me),
      ),
    ));
    if (match == null || !mounted) return;
    AppAnalytics.logEvent('match_lineup_updated');
    setState(() => _match = match);
  }

  Future<void> _toggleVisibility(MatchDetails match) async {
    if (_isSavingVisibility) return;
    final failed =
        AppLocalizations.of(context)!.uiCouldNotChangeTheVisibilityTry;
    if (!match.lineupVisible) {
      final isSure = await showAdaptiveDialog<bool>(
        context: context,
        builder: (_) => const LineupVisibilityConfirmationDialog(),
      );
      if (isSure != true || !mounted) return;
    }

    setState(() => _isSavingVisibility = true);
    try {
      final updated = await MatchRepository.updateMatchLineupVisibility(
        match.id,
        !match.lineupVisible,
      );
      AppAnalytics.logEvent(
        'match_lineup_visibility_updated',
        parameters: {'lineup_visible': updated.lineupVisible},
      );
      if (mounted) setState(() => _match = updated);
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      _showMessage(failed);
    } finally {
      if (mounted) setState(() => _isSavingVisibility = false);
    }
  }

  Future<void> _editTraining(MatchDetails training) async {
    final cubit = MatchProgrammeCubit();
    final isSaved = await showCupertinoModalBottomSheet<bool>(
      expand: true,
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: CreateMatchPage(
          matches: const [],
          eventType: KopaEventType.training,
          initialMatch: training,
        ),
      ),
    );
    await cubit.close();
    if (isSaved == true && mounted) await _reload();
  }

  Future<void> _enterResult(MatchDetails match) async {
    final score = await showMatchScoreSheet(
      context: context,
      match: match,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      homeScore: match.homeTeamScore,
      awayScore: match.awayTeamScore,
      onSave: (home, away) =>
          MatchRepository.updateMatchScore(match.id, home, away),
    );
    if (score == null || !mounted) return;
    AppAnalytics.logEvent('match_score_updated');
    await _reload();
  }

  Future<void> _delete(MatchDetails match) async {
    final l10n = AppLocalizations.of(context)!;
    final title =
        match.isTraining ? l10n.eventDeleteTraining : l10n.matchDelete;
    if (!await confirmMatchDeletion(context, title)) return;
    try {
      await MatchRepository.deleteMatch(match.id);
      if (!mounted) return;
      final navigator = Navigator.of(context);
      navigator.canPop()
          ? navigator.pop(true)
          : GoRouter.of(context).go(AppRouter.match);
    } catch (_) {
      if (mounted) {
        await showMatchDeletionError(context, l10n.matchDeleteFailed);
      }
    }
  }

  Future<void> _deleteEvent(int id) async {
    final l10n = AppLocalizations.of(context)!;
    if (!await confirmMatchDeletion(context, l10n.matchEventDelete)) return;
    try {
      await MatchRepository.deleteMatchEvent(id);
      if (mounted) await _reload();
    } catch (_) {
      if (mounted) {
        await showMatchDeletionError(context, l10n.matchDeleteFailed);
      }
    }
  }

  Future<void> _reorderEvents(List<int> ids) async {
    await MatchRepository.reorderMatchEvents(widget.matchId, ids);
    if (mounted) await _reload();
  }

  Future<void> _openMatchPoll() async {
    final match = _match;
    if (match == null) return;
    final isSaved =
        await openMatchPollEditor(context, match, _squad ?? const []);
    if (isSaved && mounted) await _reload();
  }

  Future<void> _addEvent() async {
    try {
      if (!_isLoaded) await _refresh();
      final match = _match;
      final squad = _squad;
      final user = _user;
      if (!mounted || match == null || squad == null || user == null) return;

      final loanPlayers = [
        ...?match.externalPlayerDetailsList?.map(MatchPlayer.external),
      ];
      // The players in the match come first in the list: the selected
      // ones, or everybody who signed up when nobody is selected.
      final attending = match.attendingAttendanceDetails;
      final selected = attending.where((a) => a.isSelected == true);
      await showAddMatchEventModal(
        context,
        widget.matchId,
        [...squad.map(MatchPlayer.user), ...loanPlayers],
        user,
        _refresh,
        matchDayPlayerIds: {
          for (final attendance in selected.isNotEmpty ? selected : attending)
            MatchPlayer.user(attendance.userDetails).stableId,
          for (final player in loanPlayers) player.stableId,
        },
        opponentName: match.opponentName(user.teamDetails?.title),
      );
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
    }
  }

  Future<void> _openMap(MatchDetails match) => launchUrl(
        Uri.parse(
          'https://www.google.com/maps/search/?api=1'
          '&query=${Uri.encodeComponent(match.location)}',
        ),
        mode: LaunchMode.externalApplication,
      );
}
