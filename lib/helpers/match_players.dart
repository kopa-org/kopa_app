import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/player_line.dart';

/// Who took part in [match]: everybody who signed up and was not left out,
/// and the loan players. The same rule as the server's `played?/1`, which
/// also decides who can be voted for.
List<MatchPlayer> matchParticipants(MatchDetails match) => [
      for (final attendance in match.attendingAttendanceDetails)
        if (attendance.isSelected != false)
          MatchPlayer.user(attendance.userDetails),
      ...(match.externalPlayerDetailsList ?? const [])
          .map(MatchPlayer.external),
    ];

/// [players] by line: from the goalkeeper and up the pitch, or from the
/// attack and back when [attackFirst]. Players without a position come last.
List<MatchPlayer> playersByLine(
  List<MatchPlayer> players, {
  bool attackFirst = false,
}) {
  int rank(MatchPlayer player) {
    final line = PlayerLine.of(player.position);
    if (line == PlayerLine.unknown) return PlayerLine.values.length;
    return attackFirst ? -line.index : line.index;
  }

  final indexed = players.indexed.toList()
    ..sort((a, b) {
      final byLine = rank(a.$2).compareTo(rank(b.$2));
      return byLine != 0 ? byLine : a.$1.compareTo(b.$1);
    });
  return [for (final (_, player) in indexed) player];
}

/// [player]'s first name, with the last initial when somebody else in
/// [among] has the same one.
String shortNameOf(MatchPlayer player, Iterable<MatchPlayer> among) {
  final first = _firstName(player.name);
  final parts = player.name.trim().split(RegExp(r'\s+'));
  final shared = among.any((other) =>
      other.stableId != player.stableId && _firstName(other.name) == first);
  if (!shared || parts.length < 2) return first;
  return '$first ${parts.last.characters.first}.';
}

String _firstName(String name) => name.trim().split(RegExp(r'\s+')).first;
