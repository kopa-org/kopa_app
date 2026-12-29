import 'package:kopa/model/match_log.dart';

/// Somebody on the team, as the statistics show them.
class StatPlayer {
  final int id;
  final String name;
  final String? position;

  const StatPlayer({required this.id, required this.name, this.position});
}

/// The numbers players are ranked by.
enum PlayerMetric { goals, assists, matches, votes, playerOfTheMatch, cards }

/// What a player did over a number of matches.
class PlayerTotals {
  final int matches;
  final int goals;
  final int assists;
  final int votes;
  final int playerOfTheMatch;
  final int yellow;
  final int red;

  const PlayerTotals({
    this.matches = 0,
    this.goals = 0,
    this.assists = 0,
    this.votes = 0,
    this.playerOfTheMatch = 0,
    this.yellow = 0,
    this.red = 0,
  });

  int get cards => yellow + red;

  int of(PlayerMetric metric) => switch (metric) {
        PlayerMetric.goals => goals,
        PlayerMetric.assists => assists,
        PlayerMetric.matches => matches,
        PlayerMetric.votes => votes,
        PlayerMetric.playerOfTheMatch => playerOfTheMatch,
        PlayerMetric.cards => cards,
      };

  PlayerTotals plus(MatchLogPlayer match) => PlayerTotals(
        matches: matches + 1,
        goals: goals + match.goals,
        assists: assists + match.assists,
        votes: votes + match.votes,
        playerOfTheMatch: playerOfTheMatch + (match.playerOfTheMatch ? 1 : 0),
        yellow: yellow + match.yellow,
        red: red + match.red,
      );
}

/// A place in a list, where players with the same number share it: after two
/// players on a shared 2nd place comes number 4.
typedef Placing = ({int rank, bool shared});

class RankedPlayer {
  final StatPlayer player;
  final PlayerTotals totals;
  final int value;
  final Placing placing;

  const RankedPlayer({
    required this.player,
    required this.totals,
    required this.value,
    required this.placing,
  });
}

/// Which matches the team's numbers are about.
enum MatchFilter { all, withMe, withoutMe }

/// The team's results over a number of matches.
class TeamSummary {
  /// Oldest first.
  final List<MatchLogEntry> matches;

  const TeamSummary(this.matches);

  int get played => matches.length;
  int get wins => matches.where((match) => match.isWin).length;
  int get draws => matches.where((match) => match.isDraw).length;
  int get losses => played - wins - draws;
  int get points => matches.fold(0, (sum, match) => sum + match.points);
  int get goalsFor => matches.fold(0, (sum, match) => sum + match.ownScore);
  int get goalsAgainst =>
      matches.fold(0, (sum, match) => sum + match.opponentScore);
  int get goalDifference => goalsFor - goalsAgainst;
  int get cleanSheets =>
      matches.where((match) => match.opponentScore == 0).length;

  /// Zero without matches, never "not a number".
  double get averageFor => played == 0 ? 0 : goalsFor / played;
  double get averageAgainst => played == 0 ? 0 : goalsAgainst / played;

  /// The latest five, newest last.
  List<MatchLogEntry> get form => matches.sublist(played > 5 ? played - 5 : 0);
}

/// One season's statistics, all counted from the same list of matches, so
/// that every tab shows the same numbers.
class SeasonStats {
  /// Every finished match, oldest first.
  final List<MatchLogEntry> matches;

  /// Everybody with a place in the lists, with or without matches.
  final List<StatPlayer> players;

  /// The signed-in user; null when unknown.
  final int? userId;

  final Map<int, PlayerTotals> _totals;

  SeasonStats._(this.matches, this.players, this.userId, this._totals);

  /// [squad] is the team today. Somebody who has left keeps their numbers if
  /// their name is in [formerNames]; without a name they cannot be shown.
  ///
  /// With [onlyPlayed], squad members without a match are left out: for a
  /// finished season, where the squad of today says nothing about who was
  /// there. [nonPlayers] are coaches and leaders, who only count if they did
  /// play.
  factory SeasonStats({
    required List<MatchLogEntry> matches,
    required List<StatPlayer> squad,
    Map<int, String> formerNames = const {},
    Set<int> nonPlayers = const {},
    bool onlyPlayed = false,
    int? userId,
  }) {
    final sorted = [...matches]..sort((a, b) => a.date.compareTo(b.date));
    final totals = <int, PlayerTotals>{};
    for (final match in sorted) {
      for (final player in match.players) {
        totals[player.userId] =
            (totals[player.userId] ?? const PlayerTotals()).plus(player);
      }
    }

    final inSquad = {for (final player in squad) player.id};
    final players = [
      for (final player in squad)
        if (totals.containsKey(player.id) ||
            (!onlyPlayed && !nonPlayers.contains(player.id)))
          player,
      for (final id in totals.keys)
        if (!inSquad.contains(id))
          if (formerNames[id] case final name?) StatPlayer(id: id, name: name),
    ];
    return SeasonStats._(sorted, players, userId, totals);
  }

  bool get isEmpty => matches.isEmpty;

  PlayerTotals totalsOf(int? playerId) =>
      _totals[playerId] ?? const PlayerTotals();

  /// Everybody by [metric], most first; equal numbers share a place and are
  /// listed by name. Cards: the total counts, and red before yellow.
  List<RankedPlayer> ranking(PlayerMetric metric) {
    int value(StatPlayer player) => totalsOf(player.id).of(metric);

    final sorted = [...players]..sort((a, b) {
        final byValue = value(b).compareTo(value(a));
        if (byValue != 0) return byValue;
        if (metric == PlayerMetric.cards) {
          final byRed = totalsOf(b.id).red.compareTo(totalsOf(a.id).red);
          if (byRed != 0) return byRed;
        }
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });

    return [
      for (final player in sorted)
        RankedPlayer(
          player: player,
          totals: totalsOf(player.id),
          value: value(player),
          placing: _placing(value(player), sorted.map(value)),
        ),
    ];
  }

  /// [playerId]'s place by [metric]; null when they are not in the lists.
  Placing? placingOf(int? playerId, PlayerMetric metric) {
    if (!players.any((player) => player.id == playerId)) return null;
    return _placing(
      totalsOf(playerId).of(metric),
      players.map((player) => totalsOf(player.id).of(metric)),
    );
  }

  static Placing _placing(int value, Iterable<int> all) => (
        rank: 1 + all.where((other) => other > value).length,
        shared: all.where((other) => other == value).length > 1,
      );

  /// The highest anybody has.
  int bestOf(PlayerMetric metric) => players.fold(0, (best, player) {
        final value = totalsOf(player.id).of(metric);
        return value > best ? value : best;
      });

  /// Everybody the user can compare with, most matches first.
  List<StatPlayer> get teammates => [
        for (final row in ranking(PlayerMetric.matches))
          if (row.player.id != userId) row.player,
      ];

  bool matchesFilter(MatchLogEntry match, MatchFilter filter) {
    final me = userId;
    if (filter == MatchFilter.all || me == null) return true;
    return (match.player(me) != null) == (filter == MatchFilter.withMe);
  }

  TeamSummary summary(MatchFilter filter) => TeamSummary([
        for (final match in matches)
          if (matchesFilter(match, filter)) match,
      ]);

  /// The newest match in [filter]; null when there is none.
  int? latestIndex(MatchFilter filter) {
    for (var i = matches.length - 1; i >= 0; i--) {
      if (matchesFilter(matches[i], filter)) return i;
    }
    return null;
  }
}

/// The first name, with as much of the rest as it takes to tell the player
/// from others in [everybody]: "Jonas", "Jonas K." or the full name.
String shortNameAmong(String name, Iterable<String> everybody) {
  final parts = name.trim().split(RegExp(r'\s+'));
  final first = parts.first;
  final others = [
    for (final other in everybody)
      if (other != name && other.trim().split(RegExp(r'\s+')).first == first)
        other.trim(),
  ];
  if (others.isEmpty || parts.length == 1) return first;

  final last = parts.last;
  final withInitial = '$first ${last.substring(0, 1).toUpperCase()}.';
  final sameInitial = others.any((other) {
    final otherParts = other.split(RegExp(r'\s+'));
    return otherParts.length > 1 &&
        otherParts.last.substring(0, 1).toUpperCase() ==
            last.substring(0, 1).toUpperCase();
  });
  return sameInitial ? name.trim() : withInitial;
}
