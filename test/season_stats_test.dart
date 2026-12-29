import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/season_stats.dart';

const _squad = [
  StatPlayer(id: 1, name: 'Mads Testesen'),
  StatPlayer(id: 2, name: 'Sofie Holm'),
  StatPlayer(id: 3, name: 'Ahmed Ali'),
  StatPlayer(id: 4, name: 'Bo Bent'),
];

MatchLogEntry _match(
  int day,
  int own,
  int other,
  Map<int, Map<String, Object>> players,
) =>
    MatchLogEntry.fromJson({
      'event_id': day,
      'date': DateTime.utc(2026, 9, day, 18).toIso8601String(),
      'opponent': 'Modstander $day',
      'own_score': own,
      'opponent_score': other,
      'players': [
        for (final MapEntry(:key, :value) in players.entries)
          {
            'user_id': key,
            'goals': 0,
            'assists': 0,
            'votes': 0,
            'player_of_the_match': false,
            'yellow': 0,
            'red': 0,
            ...value,
          },
      ],
    });

void main() {
  final matches = [
    // Out of order on purpose.
    _match(20, 2, 2, {
      1: {'goals': 1, 'yellow': 1},
      2: {'goals': 1, 'red': 1},
    }),
    _match(6, 3, 0, {
      1: {'goals': 1, 'player_of_the_match': true},
      2: {'goals': 1},
      3: {'goals': 1},
    }),
    _match(13, 1, 4, {
      2: {'votes': 3},
      3: {'yellow': 1},
    }),
  ];
  final stats = SeasonStats(matches: matches, squad: _squad, userId: 1);

  group('ranking', () {
    test('equal numbers share a place, and the next place is skipped', () {
      final goals = stats.ranking(PlayerMetric.goals);
      expect(
        [for (final row in goals) (row.player.id, row.value, row.placing)],
        [
          (1, 2, (rank: 1, shared: true)),
          (2, 2, (rank: 1, shared: true)),
          (3, 1, (rank: 3, shared: false)),
          (4, 0, (rank: 4, shared: false)),
        ],
      );
    });

    test('one player\'s place is the same as in the list', () {
      for (final metric in PlayerMetric.values) {
        for (final row in stats.ranking(metric)) {
          expect(stats.placingOf(row.player.id, metric), row.placing);
          expect(stats.totalsOf(row.player.id).of(metric), row.value);
        }
      }
      expect(stats.placingOf(99, PlayerMetric.goals), isNull);
    });

    test('red cards come before yellow on a shared number', () {
      expect(
        stats.ranking(PlayerMetric.cards).map((row) => row.player.id),
        [2, 3, 1, 4],
      );
      expect(stats.bestOf(PlayerMetric.cards), 1);
    });
  });

  group('the team', () {
    test('all matches, oldest first', () {
      final all = stats.summary(MatchFilter.all);
      expect(all.matches.map((match) => match.eventId), [6, 13, 20]);
      expect((all.wins, all.draws, all.losses, all.points), (1, 1, 1, 4));
      expect((all.goalsFor, all.goalsAgainst), (6, 6));
      expect((all.goalDifference, all.cleanSheets), (0, 1));
      expect(all.averageFor, 2);
    });

    test('with and without the user add up to all of them', () {
      final withMe = stats.summary(MatchFilter.withMe);
      final without = stats.summary(MatchFilter.withoutMe);
      expect(withMe.matches.map((match) => match.eventId), [6, 20]);
      expect(without.matches.map((match) => match.eventId), [13]);
      expect(without.goalDifference, -3);
      expect(stats.latestIndex(MatchFilter.all), 2);
      expect(stats.latestIndex(MatchFilter.withoutMe), 1);
    });

    test('form is the latest five, newest last', () {
      final summary = TeamSummary([
        for (var day = 1; day <= 7; day++) _match(day, 1, 0, const {}),
      ]);
      expect(summary.form.map((match) => match.eventId), [3, 4, 5, 6, 7]);
    });

    test('nothing played gives zeros', () {
      final empty = SeasonStats(matches: const [], squad: _squad, userId: 1);
      final summary = empty.summary(MatchFilter.all);
      expect(empty.isEmpty, isTrue);
      expect((summary.averageFor, summary.averageAgainst), (0, 0));
      expect(empty.latestIndex(MatchFilter.all), isNull);
      expect(empty.totalsOf(1).matches, 0);
    });
  });

  group('who is on the lists', () {
    List<int> ids(SeasonStats stats) =>
        [for (final player in stats.players) player.id];

    test('somebody who left stays when their name is known', () {
      final left = [
        ...matches,
        _match(27, 1, 0, {
          8: {'goals': 1},
          9: const {},
        }),
      ];
      final stats = SeasonStats(
        matches: left,
        squad: _squad,
        formerNames: const {8: 'Kim Karl'},
        userId: 1,
      );
      expect(ids(stats), [1, 2, 3, 4, 8]);
    });

    test('a finished season lists only those who played', () {
      final stats =
          SeasonStats(matches: matches, squad: _squad, onlyPlayed: true);
      expect(ids(stats), [1, 2, 3]);
    });

    test('a coach counts only after playing', () {
      final stats = SeasonStats(
        matches: matches,
        squad: _squad,
        nonPlayers: const {3, 4},
      );
      expect(ids(stats), [1, 2, 3]);
    });

    test('teammates leave out the user, most matches first', () {
      expect([for (final mate in stats.teammates) mate.id], [2, 3, 4]);
    });
  });

  test('first names, with more when two share one', () {
    const names = ['Jonas Krogh', 'Jonas Berg', 'Jonas Bak', 'Mia Lund', 'Bo'];
    expect(shortNameAmong('Mia Lund', names), 'Mia');
    expect(shortNameAmong('Jonas Krogh', names), 'Jonas K.');
    expect(shortNameAmong('Jonas Berg', names), 'Jonas Berg');
    expect(shortNameAmong('Bo', names), 'Bo');
  });
}
