/// One finished match in the season's match by match list, with what each
/// player who took part did in it.
class MatchLogEntry {
  final int eventId;
  final DateTime date;
  final String? opponent;
  final int ownScore;
  final int opponentScore;
  final List<MatchLogPlayer> players;

  const MatchLogEntry({
    required this.eventId,
    required this.date,
    this.opponent,
    required this.ownScore,
    required this.opponentScore,
    this.players = const [],
  });

  factory MatchLogEntry.fromJson(Map<String, dynamic> json) => MatchLogEntry(
        eventId: json['event_id'] as int,
        date: DateTime.parse(json['date'] as String).toLocal(),
        opponent: json['opponent'] as String?,
        ownScore: json['own_score'] as int? ?? 0,
        opponentScore: json['opponent_score'] as int? ?? 0,
        players: [
          for (final player in json['players'] as List<dynamic>? ?? const [])
            MatchLogPlayer.fromJson(player as Map<String, dynamic>),
        ],
      );

  bool get isWin => ownScore > opponentScore;
  bool get isDraw => ownScore == opponentScore;

  /// Three for a win, one for a draw.
  int get points => isWin ? 3 : (isDraw ? 1 : 0);

  /// What [userId] did, or null when they did not play.
  MatchLogPlayer? player(int userId) {
    for (final player in players) {
      if (player.userId == userId) return player;
    }
    return null;
  }
}

class MatchLogPlayer {
  final int userId;
  final int goals;
  final int assists;
  final int votes;
  final bool playerOfTheMatch;
  final int yellow;
  final int red;

  const MatchLogPlayer({
    required this.userId,
    this.goals = 0,
    this.assists = 0,
    this.votes = 0,
    this.playerOfTheMatch = false,
    this.yellow = 0,
    this.red = 0,
  });

  factory MatchLogPlayer.fromJson(Map<String, dynamic> json) => MatchLogPlayer(
        userId: json['user_id'] as int,
        goals: json['goals'] as int? ?? 0,
        assists: json['assists'] as int? ?? 0,
        votes: json['votes'] as int? ?? 0,
        playerOfTheMatch: json['player_of_the_match'] as bool? ?? false,
        yellow: json['yellow'] as int? ?? 0,
        red: json['red'] as int? ?? 0,
      );
}
