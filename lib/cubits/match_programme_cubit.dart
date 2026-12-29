import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/match_programme_state.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/model/event_type.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/repository/team_season_repository.dart';
import 'package:kopa/state/app_data_changes.dart';
import 'package:kopa/utils/app_analytics.dart';

class MatchProgrammeCubit extends Cubit<MatchProgrammeState> {
  late final AppDataChangeSubscription _dataChanges;
  int? _teamId;

  /// Bumped per fetch, so a slow older response never overwrites a newer one.
  int _matchesGeneration = 0;

  /// [dataChanges] (by default every write in the app) reloads the schedule
  /// when events, results or seasons change anywhere.
  MatchProgrammeCubit({Stream<AppDataChange>? dataChanges})
      : super(const MatchProgrammeState()) {
    _dataChanges = AppDataChangeSubscription(
      kinds: const {
        AppDataChange.events,
        AppDataChange.results,
        AppDataChange.seasons,
      },
      changes: dataChanges,
      onChange: _refreshAfterDataChange,
    );
  }

  void _refreshAfterDataChange() {
    if (isClosed) return;
    loadMatches(showLoading: false, forceRefresh: true);
    // A change elsewhere may have started a new season.
    final teamId = _teamId;
    if (teamId != null) loadSeasons(teamId);
  }

  @override
  Future<void> close() async {
    await _dataChanges.cancel();
    return super.close();
  }

  Future<void> loadMatches({
    bool showLoading = true,
    bool forceRefresh = false,
  }) async {
    if (showLoading || state.status == MatchProgrammeStatus.initial) {
      emit(state.copyWith(
        status: MatchProgrammeStatus.loading,
        errorMessage: null,
      ));
    }

    final seasonId = state.selectedSeasonId;
    final generation = ++_matchesGeneration;
    // Drop results for a season the user has already switched away from, or
    // that a newer fetch has replaced.
    bool isStale() =>
        isClosed ||
        state.selectedSeasonId != seasonId ||
        generation != _matchesGeneration;
    try {
      final matches = await MatchRepository.getMatchSummaries(
        forceRefresh: forceRefresh,
        seasonId: seasonId,
      );
      if (isStale()) return;
      emit(state.copyWith(
        status: MatchProgrammeStatus.loaded,
        matches: matches,
        errorMessage: null,
      ));
    } catch (e) {
      if (isStale()) return;
      // A quiet refresh that fails keeps the schedule already on screen.
      if (!showLoading && state.status == MatchProgrammeStatus.loaded) return;
      emit(state.copyWith(
        status: MatchProgrammeStatus.failure,
        errorMessage: currentL10n.uiCouldNotFetchTheMatchSchedule,
      ));
    }
  }

  /// Loads the team's seasons for the season selector.
  ///
  /// A failure leaves the list empty, which hides the selector, so the match
  /// schedule itself keeps working.
  Future<void> loadSeasons(int teamId) async {
    _teamId = teamId;
    try {
      final seasons = await TeamSeasonRepository.getSeasons(teamId);
      if (isClosed) return;
      emit(state.copyWith(seasons: seasons));
    } catch (_) {
      // The selector stays hidden; the active season's matches still load.
    }
  }

  /// Shows [season]'s matches. The active season is stored as `null` so the
  /// list keeps following whichever season the backend treats as active.
  Future<void> selectSeason(SeasonDetails season) async {
    final seasonId = season.isActive ? null : season.id;
    if (seasonId == state.selectedSeasonId) return;

    AppAnalytics.logEvent(
      'match_programme_season_selected',
      parameters: {'is_active': season.isActive ? 'true' : 'false'},
    );
    emit(state.copyWith(
      selectedSeasonId: () => seasonId,
      matches: const [],
      status: MatchProgrammeStatus.loading,
    ));
    await loadMatches();
  }

  Future<void> showActiveSeason() async {
    final active = state.activeSeason;
    if (active != null) {
      await selectSeason(active);
      return;
    }
    if (state.selectedSeasonId == null) return;

    emit(state.copyWith(
      selectedSeasonId: () => null,
      matches: const [],
      status: MatchProgrammeStatus.loading,
    ));
    await loadMatches();
  }

  /// Saves whether [userId] comes and gives the place that led to, e.g. on
  /// the waitlist. Null when it could not be saved. The repository publishes
  /// the change, which reloads the list.
  Future<MatchAnswer?> answerEvent(
    MatchDetails event, {
    required bool going,
    required int userId,
  }) async {
    try {
      await (going
          ? MatchRepository.registerForMatch(event.id)
          : MatchRepository.unregisterFromMatch(event.id));
    } catch (_) {
      return null;
    }
    try {
      return MatchAnswer.of(await MatchRepository.getMatch(event.id), userId);
    } catch (_) {
      return MatchAnswer.saved(event, going: going);
    }
  }

  Future<bool> createMatch({
    required String homeTeam,
    required String awayTeam,
    required DateTime date,
    required String location,
    required DateTime? meetingTime,
    String? notes,
  }) async {
    return createEvent(
      type: KopaEventType.match,
      homeTeam: homeTeam,
      awayTeam: awayTeam,
      date: date,
      location: location,
      meetingTime: meetingTime,
      notes: notes,
    );
  }

  Future<bool> createEvent({
    required KopaEventType type,
    String? homeTeam,
    String? awayTeam,
    required DateTime date,
    required String location,
    DateTime? meetingTime,
    String? category,
    String? notes,
    List<DateTime>? occurrences,
  }) async {
    emit(state.copyWith(
      status: MatchProgrammeStatus.creating,
      errorMessage: null,
    ));

    try {
      await MatchRepository.createEvent(
        type: type,
        firstTeam: homeTeam,
        secondTeam: awayTeam,
        date: date,
        location: location,
        meetingTime: meetingTime,
        category: category,
        notes: notes,
        occurrences: occurrences,
      );
      AppAnalytics.logEvent(
        type == KopaEventType.training ? 'training_created' : 'match_created',
      );
      await loadMatches(forceRefresh: true);
      return true;
    } catch (e) {
      emit(state.copyWith(
        status: MatchProgrammeStatus.loaded,
        errorMessage: currentL10n.eventCreateMatchFailed,
      ));
      return false;
    }
  }
}
