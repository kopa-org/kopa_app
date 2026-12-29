import 'dart:async';

import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/in_form_player_cubit.dart';
import 'package:kopa/cubits/in_form_state.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/repository/in_form_repository.dart';
import 'package:kopa/repository/team_season_repository.dart';
import 'package:kopa/state/app_data_changes.dart';

typedef InFormLeaderboardLoader = Future<InFormLeaderboard> Function({
  required int teamId,
  required InFormPeriod period,
  String? position,
  int? seasonId,
});

typedef InFormSeasonsLoader = Future<List<SeasonDetails>> Function(int teamId);

class InFormCubit extends Cubit<InFormState> {
  /// The table stays alive behind the other statistics tabs, so
  /// [dataChanges] (by default every write in the app) keeps it current.
  ///
  /// With [ownUserId], that player's latest match is loaded as well.
  InFormCubit({
    this.ownUserId,
    InFormLeaderboardLoader? loader,
    InFormPlayerLoader? playerLoader,
    InFormSeasonsLoader? seasonsLoader,
    Stream<AppDataChange>? dataChanges,
  })  : _loader = loader ?? InFormRepository.getLeaderboard,
        _playerLoader = playerLoader ?? InFormRepository.getPlayerBreakdown,
        _seasonsLoader = seasonsLoader ?? TeamSeasonRepository.getSeasons,
        super(const InFormState()) {
    _dataChanges = AppDataChangeSubscription(
      kinds: const {
        AppDataChange.events,
        AppDataChange.results,
        AppDataChange.polls,
        AppDataChange.seasons,
      },
      changes: dataChanges,
      onChange: () {
        if (state.teamId == null) return;
        // A started season changes the list and what "active" means.
        _seasonsRequested = false;
        refresh();
      },
    );
  }

  final int? ownUserId;
  final InFormLeaderboardLoader _loader;
  final InFormPlayerLoader _playerLoader;
  final InFormSeasonsLoader _seasonsLoader;
  late final AppDataChangeSubscription _dataChanges;
  bool _seasonsRequested = false;

  /// Bumped per fetch, so a slow older response never overwrites a newer one.
  int _generation = 0;

  @override
  Future<void> close() async {
    await _dataChanges.cancel();
    return super.close();
  }

  /// Loads the season list once; a failure only hides the season selector.
  Future<void> _loadSeasons(int teamId) async {
    if (_seasonsRequested) return;
    _seasonsRequested = true;
    try {
      final seasons = await _seasonsLoader(teamId);
      if (!isClosed) emit(state.copyWith(seasons: seasons));
    } catch (_) {
      _seasonsRequested = false;
    }
  }

  /// Shows [season] (for the "Sæson" period). The active season is stored as
  /// `null` so the page keeps following the season the backend treats as
  /// active.
  Future<void> selectSeason(SeasonDetails season) =>
      showSeason(season.isActive ? null : season.id);

  Future<void> showActiveSeason() => showSeason(null);

  /// [seasonId] is null for the active season.
  Future<void> showSeason(int? seasonId) async {
    if (seasonId == state.selectedSeasonId) return;
    emit(state.copyWith(selectedSeasonId: () => seasonId));
    // The other periods do not depend on the season.
    if (state.teamId != null && state.period == InFormPeriod.currentSeason) {
      await load(state.teamId!);
    }
  }

  /// The same table again, with the old one on screen until it is in.
  Future<void> refresh() async {
    final teamId = state.teamId;
    if (teamId != null) await load(teamId, showLoading: false);
  }

  Future<void> load(int teamId, {bool showLoading = true}) async {
    if (showLoading) {
      emit(state.copyWith(
        status: InFormStatus.loading,
        teamId: teamId,
        errorMessage: null,
      ));
    }
    unawaited(_loadSeasons(teamId));

    // Drop results for filters the user has already changed, or that a newer
    // fetch has replaced.
    final generation = ++_generation;
    bool isStale() => isClosed || generation != _generation;

    final period = state.period;
    final seasonId = state.requestSeasonId;
    try {
      final leaderboard = await _loader(
        teamId: teamId,
        period: period,
        position: state.position,
        seasonId: seasonId,
      );
      if (isStale()) return;
      final own = leaderboard.rows.any((row) => row.userId == ownUserId);
      emit(state.copyWith(
        status:
            leaderboard.rows.isEmpty ? InFormStatus.empty : InFormStatus.loaded,
        leaderboard: leaderboard,
        ownLatestMatch: showLoading || !own ? () => null : null,
        errorMessage: null,
      ));
      if (!own) return;
    } catch (_) {
      if (isStale()) return;
      // A quiet refresh that fails keeps the table already on screen.
      if (!showLoading && state.status != InFormStatus.loading) return;
      emit(state.copyWith(
        status: InFormStatus.failure,
        errorMessage: currentL10n.uiCouldNotFetchInForm,
      ));
      return;
    }

    try {
      final breakdown = await _playerLoader(
        teamId: teamId,
        playerId: ownUserId!,
        period: period,
        seasonId: seasonId,
      );
      if (isStale()) return;
      // The backend lists the newest match first.
      emit(state.copyWith(
        ownLatestMatch: () => breakdown.matches.firstOrNull,
      ));
    } catch (_) {
      if (isStale()) return;
      // The table does not need it; the row is left out.
      emit(state.copyWith(ownLatestMatch: () => null));
    }
  }

  Future<void> selectPeriod(InFormPeriod period) async {
    if (period == state.period || state.teamId == null) return;
    emit(state.copyWith(period: period));
    await load(state.teamId!);
  }

  Future<void> selectPosition(String? position) async {
    if (position == state.position || state.teamId == null) return;
    emit(state.copyWith(
      position: position,
      clearPosition: position == null,
    ));
    await load(state.teamId!);
  }
}
