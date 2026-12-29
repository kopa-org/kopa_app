import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/cubits/home_state.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_wrapped.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/repository/in_form_repository.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/repository/statistics_repository.dart';
import 'package:kopa/repository/season_wrapped_repository.dart';
import 'package:kopa/repository/team_dbu_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/services/secure_storage_service.dart';
import 'package:kopa/state/app_data_changes.dart';

class HomeCubit extends Cubit<HomeState> {
  /// Whether the signed-in user can approve join requests (team owner).
  final bool Function() _canApproveJoinRequests;
  final Future<int> Function(int teamId) _countJoinRequests;
  final int? Function() _currentUserId;
  StreamSubscription<Map<String, dynamic>>? _pushSubscription;
  AppLifecycleListener? _lifecycleListener;
  late final AppDataChangeSubscription _dataChanges;
  int? _teamId;

  /// Bumped per dashboard fetch, so a slow older response never overwrites
  /// a newer one.
  int _dashboardGeneration = 0;

  /// Numbers each fetch of an event and remembers the newest one shown, so an
  /// answer just saved is not undone by a fetch that started before it.
  int _eventFetches = 0;
  final Map<int, int> _shownEventFetch = {};

  /// [pushMessages] is the data of incoming push notifications: a join
  /// request push refreshes the badge right away. [watchAppLifecycle] also
  /// refreshes it whenever the app returns to the foreground. [dataChanges]
  /// (by default every write in the app) refreshes the dashboard, which shows
  /// matches, results, polls, fines and the season state. [currentUserId]
  /// says whose In form points to load.
  HomeCubit({
    bool Function()? canApproveJoinRequests,
    Future<int> Function(int teamId)? countJoinRequests,
    int? Function()? currentUserId,
    Stream<Map<String, dynamic>>? pushMessages,
    Stream<AppDataChange>? dataChanges,
    bool watchAppLifecycle = false,
  })  : _canApproveJoinRequests = canApproveJoinRequests ?? (() => false),
        _countJoinRequests = countJoinRequests ??
            ((teamId) =>
                OnboardingRepository().countPendingJoinRequests(teamId)),
        _currentUserId = currentUserId ?? (() => null),
        super(const HomeState()) {
    _pushSubscription = pushMessages?.listen(_onPushMessage);
    if (watchAppLifecycle) {
      _lifecycleListener = AppLifecycleListener(onResume: _refreshBadge);
    }
    _dataChanges = AppDataChangeSubscription(
      kinds: AppDataChange.values.toSet(),
      changes: dataChanges,
      onChange: _refreshAfterDataChange,
    );
  }

  void _refreshAfterDataChange() {
    final teamId = _teamId;
    if (isClosed || teamId == null) return;
    unawaited(fetchDashboardData(
      teamId,
      showLoading: false,
      forceRefresh: true,
    ));
  }

  void _onPushMessage(Map<String, dynamic> data) {
    if (data['type'] != 'team_join_request') return;
    final teamId = int.tryParse('${data['team_id'] ?? ''}');
    if (teamId != null && _teamId != null && teamId != _teamId) return;
    _refreshBadge();
  }

  void _refreshBadge() {
    final teamId = _teamId;
    if (teamId != null) unawaited(loadPendingJoinRequests(teamId));
  }

  @override
  Future<void> close() async {
    await _pushSubscription?.cancel();
    await _dataChanges.cancel();
    _lifecycleListener?.dispose();
    return super.close();
  }

  /// Refreshes the orange badge on the profile button. Only team owners see
  /// join requests; everyone else always has zero.
  Future<void> loadPendingJoinRequests(int teamId) async {
    _teamId = teamId;
    if (!_canApproveJoinRequests()) {
      if (state.pendingJoinRequests != 0) {
        emit(state.copyWith(pendingJoinRequests: 0));
      }
      return;
    }
    try {
      final count = await _countJoinRequests(teamId);
      if (!isClosed) emit(state.copyWith(pendingJoinRequests: count));
    } catch (_) {
      // The badge is a hint; keep the last known count when offline.
    }
  }

  Future<void> fetchDashboardData(
    int teamId, {
    bool showLoading = true,
    bool forceRefresh = false,
  }) async {
    _teamId = teamId;
    final generation = ++_dashboardGeneration;
    bool isStale() => isClosed || generation != _dashboardGeneration;

    if (showLoading || state.status == HomeStatus.initial) {
      emit(state.copyWith(status: HomeStatus.loading));
    }
    unawaited(loadPendingJoinRequests(teamId));
    try {
      final results = await Future.wait([
        MatchRepository.getMatchSummaries(
          forceRefresh: forceRefresh || showLoading,
        ),
        _orNull(StatisticsRepository.getStatistics(teamId)),
        _orNull(FinesRepository.getFineBox()),
        _orNull(TeamDbuRepository.getStandings(teamId)),
        _orNull(StatisticsRepository.getMatchLog(teamId)),
      ]);

      final matches = results[0] as List<MatchDetails>;
      final statistics = results[1] as StatisticsResponse?;
      final fineBox = results[2] as FineBoxDetails?;
      final dbuStandings = results[3] as DbuStandings?;
      final matchLog = results[4] as List<MatchLogEntry>?;

      // The season is over once no *match* is left; weekly trainings often
      // keep going after the last match and must not hide the season end.
      final seasonOver =
          !upcomingEvents(matches, DateTime.now()).any((m) => m.isMatch);
      final lastMatch = _latestPlayed(matches);

      if (isStale()) return;
      emit(state.copyWith(
        status: HomeStatus.loaded,
        // The list leaves out the player of the match; keep the loaded one
        // on screen until it is fetched again below.
        lastMatch: lastMatch != null && lastMatch.id == state.lastMatch?.id
            ? state.lastMatch
            : lastMatch,
        matches: matches,
        // Only the event on screen is fetched again; the list is newer than
        // what was loaded for the others.
        eventDetails: {
          for (final MapEntry(:key, :value) in state.eventDetails.entries)
            if (key == state.selectedEventAt(DateTime.now())?.id) key: value,
        },
        statistics: statistics,
        matchLog: matchLog ?? state.matchLog,
        fineBox: fineBox,
        dbuStandings: dbuStandings,
        errorMessage: null,
        // Back on schedule: drop any stale season-over outlook.
        seasonOutlook: seasonOver ? state.seasonOutlook : null,
        seasonWrapped: seasonOver ? state.seasonWrapped : null,
      ));

      unawaited(_loadSelectedEvent());
      unawaited(_loadLastMatch(lastMatch, isStale));
      unawaited(_loadInForm(teamId, statistics, isStale));

      // Nothing left to play: find out whether the next season is out yet.
      // Loaded after the dashboard so a slow DBU lookup never blocks it.
      if (seasonOver &&
          (state.seasonOutlook == null || showLoading || forceRefresh)) {
        unawaited(loadSeasonOutlook(teamId));
      }
      if (seasonOver &&
          (state.seasonWrapped == null || showLoading || forceRefresh)) {
        unawaited(loadSeasonWrapped(teamId));
      }
    } catch (e) {
      if (isStale()) return;
      // A quiet refresh that fails keeps the dashboard already on screen.
      if (!showLoading && state.status == HomeStatus.loaded) {
        return;
      }
      emit(state.copyWith(
        status: HomeStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  static MatchDetails? _latestPlayed(List<MatchDetails> matches) {
    MatchDetails? latest;
    for (final match in matches) {
      if (match.hasMatchBeenPlayed &&
          (latest == null || match.date.isAfter(latest.date))) {
        latest = match;
      }
    }
    return latest;
  }

  Future<void> _loadLastMatch(
    MatchDetails? match,
    bool Function() isStale,
  ) async {
    if (match == null) return;
    final details = await _orNull(MatchRepository.getMatch(match.id));
    // The summary remains usable when the optional details fail.
    if (details != null && !isStale()) emit(state.copyWith(lastMatch: details));
  }

  /// In form is a feature of its own: a team without it has no rows, and
  /// then nothing about it is asked for or shown.
  Future<void> _loadInForm(
    int teamId,
    StatisticsResponse? statistics,
    bool Function() isStale,
  ) async {
    final userId = _currentUserId();
    if (userId == null ||
        statistics == null ||
        !statistics.inFormRows.any((row) => row.userId == userId)) {
      if (state.inForm != null) emit(state.copyWith(inForm: null));
      return;
    }
    final breakdown = await _orNull(InFormRepository.getPlayerBreakdown(
      teamId: teamId,
      playerId: userId,
      period: InFormPeriod.currentSeason,
    ));
    if (breakdown != null && !isStale()) {
      emit(state.copyWith(inForm: breakdown));
    }
  }

  /// Shows [eventId] in the big card and loads who is coming.
  Future<void> selectEvent(int eventId) async {
    if (state.selectedEventId == eventId) return;
    emit(state.copyWith(selectedEventId: eventId));
    if (!state.eventDetails.containsKey(eventId)) await _loadSelectedEvent();
  }

  Future<void> _loadSelectedEvent() async {
    final event = state.selectedEventAt(DateTime.now());
    if (event == null) return;
    await _loadEvent(event.id);
  }

  Future<void> _loadEvent(int eventId) async {
    final fetch = ++_eventFetches;
    final details = await _orNull(MatchRepository.getMatch(eventId));
    if (details == null || isClosed) return;
    final squad = details.usesSquadSelection
        ? await _orNull(UsersRepository.getSquad())
        : null;
    if (isClosed || fetch < (_shownEventFetch[eventId] ?? 0)) return;
    _shownEventFetch[eventId] = fetch;
    emit(state.copyWith(
      eventDetails: {...state.eventDetails, eventId: details},
      squad: squad,
    ));
  }

  /// Checks DBU for the team's next season. [refresh] is the manager's
  /// "check again", which asks the backend to bypass its cache.
  Future<void> loadSeasonOutlook(int teamId, {bool refresh = false}) async {
    if (state.isCheckingSeasonOutlook) return;
    emit(state.copyWith(isCheckingSeasonOutlook: true));

    DbuSeasonOutlook? outlook;
    try {
      outlook = await TeamDbuRepository.getSeasonOutlook(
        teamId,
        refresh: refresh,
      );
    } catch (_) {
      // Keep what we had; without any answer the screen shows "waiting".
      outlook = state.seasonOutlook ??
          const DbuSeasonOutlook(status: DbuSeasonOutlookStatus.waiting);
    }

    if (isClosed) return;
    emit(state.copyWith(
      seasonOutlook: outlook,
      isCheckingSeasonOutlook: false,
    ));
  }

  /// Loads the ended season's Wrapped and whether this device has seen it.
  Future<void> loadSeasonWrapped(int teamId) async {
    if (state.isLoadingSeasonWrapped) return;
    emit(state.copyWith(isLoadingSeasonWrapped: true));

    SeasonWrapped? wrapped;
    var seen = state.hasSeenSeasonWrapped ?? false;
    try {
      wrapped = await SeasonWrappedRepository.getSeasonWrapped(teamId);
      final seasonId = wrapped.seasonId;
      if (seasonId != null) {
        seen = await _hasSeenWrapped(teamId, seasonId);
      }
    } catch (_) {
      wrapped = state.seasonWrapped;
    }

    if (isClosed) return;
    emit(state.copyWith(
      seasonWrapped: wrapped,
      hasSeenSeasonWrapped: seen,
      isLoadingSeasonWrapped: false,
    ));
  }

  /// Opening (or skipping) the Wrapped moves home on to the season-over state.
  Future<void> markSeasonWrappedSeen(int teamId) async {
    final seasonId = state.seasonWrapped?.seasonId;
    emit(state.copyWith(hasSeenSeasonWrapped: true));
    if (seasonId == null) return;
    try {
      await SecureStorageService.setSeasonWrappedSeen(teamId, seasonId);
    } catch (_) {
      // Seen only for this session when storage is unavailable.
    }
  }

  Future<bool> _hasSeenWrapped(int teamId, int seasonId) async {
    try {
      return await SecureStorageService.hasSeenSeasonWrapped(teamId, seasonId);
    } catch (_) {
      return false;
    }
  }

  /// Parts of the dashboard may fail on their own; the rest still shows.
  static Future<T?> _orNull<T>(Future<T> request) async {
    try {
      return await request;
    } catch (_) {
      return null;
    }
  }

  /// Saves the player's answer to an event and shows it once the server has
  /// it, with the place it gave: in, or on the waitlist. False when it could
  /// not be saved.
  Future<bool> answerEvent(int eventId, {required bool going}) async {
    if (state.savingEventId != null) return false;
    emit(state.copyWith(savingEventId: eventId));
    try {
      // The repository publishes the change, which refreshes the dashboard.
      await (going
          ? MatchRepository.registerForMatch(eventId)
          : MatchRepository.unregisterFromMatch(eventId));
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(
          savingEventId: null,
          answerFailures: state.answerFailures + 1,
        ));
      }
      return false;
    }
    await _loadEvent(eventId);
    if (!isClosed) emit(state.copyWith(savingEventId: null));
    return true;
  }
}
