import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/statistics_state.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/repository/statistics_repository.dart';
import 'package:kopa/repository/team_season_repository.dart';
import 'package:kopa/state/app_data_changes.dart';
import 'package:kopa/utils/app_analytics.dart';

class StatisticsCubit extends Cubit<StatisticsState> {
  final int teamId;
  late final AppDataChangeSubscription _dataChanges;

  /// Bumped per fetch, so a slow older response never overwrites a newer one.
  int _statisticsGeneration = 0;

  /// The statistics tab stays alive in the background, so [dataChanges] (by
  /// default every write in the app) keeps it current: results, attendance,
  /// votes, ratings and fines all feed into the numbers.
  StatisticsCubit({required this.teamId, Stream<AppDataChange>? dataChanges})
      : super(const StatisticsState()) {
    _dataChanges = AppDataChangeSubscription(
      kinds: AppDataChange.values.toSet(),
      changes: dataChanges,
      onChange: _refreshAfterDataChange,
    );
  }

  void _refreshAfterDataChange() {
    if (isClosed) return;
    loadStatistics(showLoading: false);
    // A started season changes the selector and what "active" means.
    _loadSeasons();
  }

  @override
  Future<void> close() async {
    await _dataChanges.cancel();
    return super.close();
  }

  Future<void> load() async {
    await Future.wait([loadStatistics(), _loadSeasons()]);
  }

  Future<void> loadStatistics({bool showLoading = true}) async {
    if (showLoading) {
      emit(state.copyWith(status: StatisticsStatus.loading));
    }

    final seasonId = state.selectedSeasonId;
    final generation = ++_statisticsGeneration;
    // Drop results for a season the user has already switched away from, or
    // that a newer fetch has replaced.
    bool isStale() =>
        isClosed ||
        state.selectedSeasonId != seasonId ||
        generation != _statisticsGeneration;
    try {
      final stats = await StatisticsRepository.getStatistics(
        teamId,
        seasonId: seasonId,
      );
      if (isStale()) return;
      emit(state.copyWith(
        status: StatisticsStatus.loaded,
        stats: () => stats,
      ));
    } catch (_) {
      if (isStale()) return;
      // A quiet refresh that fails keeps the numbers already on screen.
      if (!showLoading && state.stats != null) return;
      emit(state.copyWith(status: StatisticsStatus.failure));
    }
  }

  /// A failure leaves the list empty, which hides the season selector.
  Future<void> _loadSeasons() async {
    try {
      final seasons = await TeamSeasonRepository.getSeasons(teamId);
      if (isClosed) return;
      emit(state.copyWith(seasons: seasons));
    } catch (_) {
      // The active season's statistics still load without the selector.
    }
  }

  /// Shows [season]'s statistics. The active season is stored as `null` so
  /// the page keeps following whichever season the backend treats as active.
  Future<void> selectSeason(SeasonDetails season) async {
    final seasonId = season.isActive ? null : season.id;
    if (seasonId == state.selectedSeasonId) return;

    AppAnalytics.logEvent(
      'statistics_season_selected',
      parameters: {'is_active': season.isActive ? 'true' : 'false'},
    );
    emit(state.copyWith(
      selectedSeasonId: () => seasonId,
      stats: () => null,
      status: StatisticsStatus.loading,
    ));
    await loadStatistics();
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
      stats: () => null,
      status: StatisticsStatus.loading,
    ));
    await loadStatistics();
  }
}
