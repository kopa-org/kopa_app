import 'package:equatable/equatable.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/model/user_details.dart';

enum StatisticsStatus { loading, loaded, failure }

class StatisticsState extends Equatable {
  final StatisticsStatus status;

  /// The totals the backend counts. Only used for the names of players who
  /// have left the team, so the page works without them.
  final StatisticsResponse? stats;

  /// The season match by match, which every number is counted from; null
  /// until it has loaded.
  final List<MatchLogEntry>? matches;
  final List<UserDetails> squad;

  /// The DBU table for the team's current pool.
  final DbuStandings? standings;

  /// The team's seasons, active first and then newest first.
  final List<SeasonDetails> seasons;

  /// The season being viewed. `null` means the team's active season.
  final int? selectedSeasonId;

  const StatisticsState({
    this.status = StatisticsStatus.loading,
    this.stats,
    this.matches,
    this.squad = const [],
    this.standings,
    this.seasons = const [],
    this.selectedSeasonId,
  });

  SeasonDetails? get activeSeason {
    for (final season in seasons) {
      if (season.isActive) return season;
    }
    return null;
  }

  /// The season shown in the selector, falling back to the active season.
  SeasonDetails? get selectedSeason {
    final selectedId = selectedSeasonId;
    if (selectedId == null) return activeSeason;

    for (final season in seasons) {
      if (season.id == selectedId) return season;
    }
    return activeSeason;
  }

  /// True while a finished season is shown instead of the active one.
  bool get isViewingPastSeason {
    final selected = selectedSeason;
    return selectedSeasonId != null && selected != null && !selected.isActive;
  }

  /// The season's numbers for [userId]; null until they have loaded.
  SeasonStats? seasonStats(int? userId) {
    final matches = this.matches;
    if (matches == null) return null;
    final boards = stats?.leaderboards;
    return SeasonStats(
      matches: matches,
      squad: [
        for (final user in squad)
          StatPlayer(id: user.id, name: user.name, position: user.position),
      ],
      formerNames: {
        if (boards != null)
          for (final row in [
            ...boards.matchesPlayed,
            ...boards.topScorers,
            ...boards.assists,
            ...boards.mostVotes,
          ])
            row.userId: row.userName,
      },
      nonPlayers: {
        for (final user in squad)
          if (!user.playsMatches) user.id,
      },
      onlyPlayed: isViewingPastSeason,
      userId: userId,
    );
  }

  StatisticsState copyWith({
    StatisticsStatus? status,
    StatisticsResponse? Function()? stats,
    List<MatchLogEntry>? Function()? matches,
    List<UserDetails>? squad,
    DbuStandings? standings,
    List<SeasonDetails>? seasons,
    int? Function()? selectedSeasonId,
  }) {
    return StatisticsState(
      status: status ?? this.status,
      stats: stats != null ? stats() : this.stats,
      matches: matches != null ? matches() : this.matches,
      squad: squad ?? this.squad,
      standings: standings ?? this.standings,
      seasons: seasons ?? this.seasons,
      selectedSeasonId:
          selectedSeasonId != null ? selectedSeasonId() : this.selectedSeasonId,
    );
  }

  @override
  List<Object?> get props => [
        status,
        stats,
        matches,
        squad,
        standings,
        seasons,
        selectedSeasonId,
      ];
}
