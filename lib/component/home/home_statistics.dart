import 'package:intl/intl.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/statistics.dart';

/// A place in a team ranking, shared when others have the same number.
class TeamRank {
  final int rank;
  final bool shared;

  const TeamRank(this.rank, {this.shared = false});

  /// Where [userId] is among [values], or null when they are not in it.
  static TeamRank? of(int userId, Map<int, num> values) {
    final own = values[userId];
    if (own == null) return null;
    return TeamRank(
      values.values.where((value) => value > own).length + 1,
      shared: values.values.where((value) => value == own).length > 1,
    );
  }

  String label(AppLocalizations l10n) =>
      shared ? l10n.homeRankShared(rank) : l10n.homeRank(rank);
}

/// "18,5" in Danish, "18.5" in English; whole numbers without decimals.
String localNumber(AppLocalizations l10n, double value) =>
    NumberFormat('0.#', l10n.localeName).format(value);

/// The same with a plus for points won.
String signedNumber(AppLocalizations l10n, double value) =>
    '${value > 0 ? '+' : ''}${localNumber(l10n, value)}';

/// The signed-in player's season in the numbers Home shows.
class HomeStatistics {
  /// Matches drawn one by one on the cards. A season can have thirty, which
  /// would leave each a few pixels.
  static const maxMatchesShown = 9;

  final int goals;
  final TeamRank? goalsRank;
  final int assists;
  final TeamRank? assistsRank;

  /// In form this season. Null when the team does not have In form.
  final double? form;
  final TeamRank? formRank;

  /// Points in the latest matches, oldest first; null for one not played.
  final List<double?> formByMatch;

  final int matches;

  /// The team's matches so far, or null when that list is missing.
  final int? teamMatches;

  /// The latest matches, oldest first: whether the player was in them.
  final List<bool> played;

  /// Null when neither the ranking nor the match list says.
  final int? votes;
  final int? playerOfTheMatch;
  final int yellowCards;
  final int redCards;

  const HomeStatistics({
    this.goals = 0,
    this.goalsRank,
    this.assists = 0,
    this.assistsRank,
    this.form,
    this.formRank,
    this.formByMatch = const [],
    this.matches = 0,
    this.teamMatches,
    this.played = const [],
    this.votes,
    this.playerOfTheMatch,
    this.yellowCards = 0,
    this.redCards = 0,
  });

  factory HomeStatistics.of({
    required int userId,
    required StatisticsResponse statistics,
    required List<MatchLogEntry> matchLog,
    required InFormPlayerBreakdown? inForm,
  }) {
    Map<int, num> board(List<LeaderboardRow> rows) =>
        {for (final row in rows) row.userId: row.value};

    final player = statistics.player;
    final boards = statistics.leaderboards;
    final form = {
      for (final row in statistics.inFormRows) row.userId: row.total,
    };
    final own = [for (final match in matchLog) match.player(userId)];
    final voteBoard = board(boards.mostVotes);
    final formMatches = [
      ...?inForm?.matches
    ]..sort((a, b) => (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)));

    return HomeStatistics(
      goals: player.goalsScored,
      // Being "joint last with nothing" is not worth saying.
      goalsRank: player.goalsScored == 0
          ? null
          : TeamRank.of(userId, board(boards.topScorers)),
      assists: player.assists,
      assistsRank: player.assists == 0
          ? null
          : TeamRank.of(userId, board(boards.assists)),
      form: form[userId],
      formRank: TeamRank.of(userId, form),
      formByMatch: _latest([
        for (final match in formMatches) match.played ? match.total : null,
      ]),
      matches: matchLog.isEmpty
          ? player.matchesPlayed
          : own.where((match) => match != null).length,
      teamMatches: matchLog.isEmpty ? null : matchLog.length,
      played: _latest([for (final match in own) match != null]),
      votes: matchLog.isEmpty
          ? voteBoard[userId]?.round()
          : own.fold<int>(0, (sum, match) => sum + (match?.votes ?? 0)),
      playerOfTheMatch: matchLog.isEmpty
          ? null
          : own.where((match) => match?.playerOfTheMatch ?? false).length,
      yellowCards: player.yellowCards,
      redCards: player.redCards,
    );
  }

  static List<T> _latest<T>(List<T> items) => items.length <= maxMatchesShown
      ? items
      : items.sublist(items.length - maxMatchesShown);
}
