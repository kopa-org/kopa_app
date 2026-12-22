import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/home_state.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/season_wrapped.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/repository/fines_repository.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/repository/statistics_repository.dart';
import 'package:kopa/repository/season_wrapped_repository.dart';
import 'package:kopa/repository/team_dbu_repository.dart';
import 'package:kopa/services/secure_storage_service.dart';
import 'package:kopa/state/app_data_changes.dart';

class HomeCubit extends Cubit<HomeState> {
  /// Whether the signed-in user can approve join requests (team owner).
  final bool Function() _canApproveJoinRequests;
  final Future<int> Function(int teamId) _countJoinRequests;
  StreamSubscription<Map<String, dynamic>>? _pushSubscription;
  AppLifecycleListener? _lifecycleListener;
  late final AppDataChangeSubscription _dataChanges;
  int? _teamId;

  /// Bumped per dashboard fetch, so a slow older response never overwrites
  /// a newer one.
  int _dashboardGeneration = 0;

  /// [pushMessages] is the data of incoming push notifications: a join
  /// request push refreshes the badge right away. [watchAppLifecycle] also
  /// refreshes it whenever the app returns to the foreground. [dataChanges]
  /// (by default every write in the app) refreshes the dashboard, which shows
  /// matches, results, polls, fines and the season state.
  HomeCubit({
    bool Function()? canApproveJoinRequests,
    Future<int> Function(int teamId)? countJoinRequests,
    Stream<Map<String, dynamic>>? pushMessages,
    Stream<AppDataChange>? dataChanges,
    bool watchAppLifecycle = false,
  })  : _canApproveJoinRequests = canApproveJoinRequests ?? (() => false),
        _countJoinRequests = countJoinRequests ??
            ((teamId) =>
                OnboardingRepository().countPendingJoinRequests(teamId)),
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
        _safeFetchStats(teamId),
        _safeFetchFineBox(),
        _safeFetchDbuStandings(teamId),
      ]);

      final matches = results[0] as List<MatchDetails>;
      final statistics = results[1] as StatisticsResponse?;
      final fineBox = results[2] as FineBoxDetails?;
      final dbuStandings = results[3] as DbuStandings?;

      MatchDetails? nextMatch;
      MatchDetails? lastMatch;

      final now = DateTime.now();
      final unplayedMatches = matches
          .where((m) =>
              !m.hasMatchBeenPlayed &&
              m.date.isAfter(now.subtract(const Duration(days: 1))))
          .toList();
      unplayedMatches.sort((a, b) => a.date.compareTo(b.date));
      if (unplayedMatches.isNotEmpty) {
        nextMatch = unplayedMatches.first;
      }
      // The season is over once no *match* is left; weekly trainings often
      // keep going after the last match and must not hide the season end.
      final seasonOver = !unplayedMatches.any((m) => m.isMatch);

      final playedMatches = matches.where((m) => m.hasMatchBeenPlayed).toList();
      playedMatches.sort((a, b) => b.date.compareTo(a.date));
      if (playedMatches.isNotEmpty) {
        lastMatch = playedMatches.first;
      }

      if (lastMatch != null) {
        try {
          lastMatch = await MatchRepository.getMatch(lastMatch.id);
        } catch (_) {
          // The summary remains usable when the optional result details fail.
        }
      }

      if (isStale()) return;
      emit(state.copyWith(
        status: HomeStatus.loaded,
        nextMatch: nextMatch,
        lastMatch: lastMatch,
        matches: matches,
        statistics: statistics,
        fineBox: fineBox,
        dbuStandings: dbuStandings,
        isRegisteringForNextMatch: false,
        errorMessage: null,
        // Back on schedule: drop any stale season-over outlook.
        seasonOutlook: seasonOver ? state.seasonOutlook : null,
        seasonWrapped: seasonOver ? state.seasonWrapped : null,
      ));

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
        emit(state.copyWith(isRegisteringForNextMatch: false));
        return;
      }
      emit(state.copyWith(
        status: HomeStatus.failure,
        errorMessage: e.toString(),
        isRegisteringForNextMatch: false,
      ));
    }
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

  Future<StatisticsResponse?> _safeFetchStats(int teamId) async {
    try {
      return await StatisticsRepository.getStatistics(teamId);
    } catch (_) {
      return null;
    }
  }

  Future<FineBoxDetails?> _safeFetchFineBox() async {
    try {
      return await FinesRepository.getFineBox();
    } catch (e) {
      return null;
    }
  }

  Future<DbuStandings?> _safeFetchDbuStandings(int teamId) async {
    try {
      return await TeamDbuRepository.getStandings(teamId);
    } catch (_) {
      return null;
    }
  }

  Future<void> registerForMatch(int matchId, int teamId) async {
    if (state.isRegisteringForNextMatch) return;

    final nextMatch = state.nextMatch;
    if (nextMatch != null && nextMatch.id == matchId) {
      emit(state.copyWith(
        nextMatch: _nextMatchWith(
          nextMatch,
          isCurrentUserRegistered: true,
          isCurrentUserSelected: nextMatch.isCurrentUserSelected,
          // With squad selection this only takes back a withdrawal; the
          // count is of picked players, which does not change.
          registeredCount:
              nextMatch.isCurrentUserRegistered || nextMatch.usesSquadSelection
                  ? nextMatch.registeredCount
                  : nextMatch.registeredCount + 1,
          unavailableCount: nextMatch.unavailableCount,
        ),
        isRegisteringForNextMatch: true,
      ));
    } else {
      emit(state.copyWith(isRegisteringForNextMatch: true));
    }

    try {
      await MatchRepository.registerForMatch(matchId);
      // The repository publishes the change, which refreshes the dashboard.
      if (!isClosed) emit(state.copyWith(isRegisteringForNextMatch: false));
    } catch (e) {
      emit(state.copyWith(
        isRegisteringForNextMatch: false,
        errorMessage: e.toString(),
      ));
      await fetchDashboardData(teamId, showLoading: false);
    }
  }

  Future<void> declineMatch(int matchId, int teamId) async {
    if (state.isRegisteringForNextMatch) return;

    final nextMatch = state.nextMatch;
    if (nextMatch != null && nextMatch.id == matchId) {
      emit(state.copyWith(
        nextMatch: _nextMatchWith(
          nextMatch,
          isCurrentUserRegistered: false,
          isCurrentUserSelected: null,
          registeredCount: nextMatch.isCurrentUserRegistered
              ? nextMatch.registeredCount > 0
                  ? nextMatch.registeredCount - 1
                  : 0
              : nextMatch.registeredCount,
          unavailableCount: nextMatch.unavailableCount + 1,
        ),
        isRegisteringForNextMatch: true,
      ));
    } else {
      emit(state.copyWith(isRegisteringForNextMatch: true));
    }

    try {
      await MatchRepository.unregisterFromMatch(matchId);
      // The repository publishes the change, which refreshes the dashboard.
      if (!isClosed) emit(state.copyWith(isRegisteringForNextMatch: false));
    } catch (e) {
      emit(state.copyWith(
        isRegisteringForNextMatch: false,
        errorMessage: e.toString(),
      ));
      await fetchDashboardData(teamId, showLoading: false);
    }
  }

  MatchDetails _nextMatchWith(
    MatchDetails match, {
    required bool isCurrentUserRegistered,
    required bool? isCurrentUserSelected,
    required int registeredCount,
    required int unavailableCount,
  }) {
    return MatchDetails(
      id: match.id,
      type: match.type,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      date: match.date,
      meetingTime: match.meetingTime,
      location: match.location,
      createdAt: match.createdAt,
      updatedAt: match.updatedAt,
      notes: match.notes,
      matchPollDetails: match.matchPollDetails,
      homeTeamScore: match.homeTeamScore,
      awayTeamScore: match.awayTeamScore,
      isHomeTeam: match.isHomeTeam,
      isCurrentUserRegistered: isCurrentUserRegistered,
      isCurrentUserAttending: isCurrentUserRegistered,
      isCurrentUserSelected: isCurrentUserSelected,
      registeredCount: registeredCount,
      unavailableCount: unavailableCount,
      selectedCount: match.selectedCount,
      availableCount: match.availableCount,
      externalPlayerCount: match.externalPlayerCount,
      teamPlayerCount: match.teamPlayerCount,
      rsvpSelectionMode: match.rsvpSelectionMode,
      maxSignups: match.maxSignups,
      lineupVisible: match.lineupVisible,
      formation: match.formation,
      latitude: match.latitude,
      longitude: match.longitude,
      attendanceDetailsList: match.attendanceDetailsList,
      matchEventDetailsList: match.matchEventDetailsList,
      playerRatingDetailsList: match.playerRatingDetailsList,
    );
  }
}
