// The rules behind Home: which events it shows, what a player's answer means,
// what waits for the leader, and the numbers on the statistics cards.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/component/home/home_statistics.dart';
import 'package:kopa/component/home/home_tasks_card.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/l10n/app_localizations_da.dart';
import 'package:kopa/l10n/app_localizations_en.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/model/user_details.dart';

final _now = DateTime(2026, 12, 22, 12);

UserDetails _user(int id, {bool leader = false, bool plays = true}) =>
    UserDetails.fromJson({
      'id': id,
      'name': 'Spiller $id',
      'email': 'p$id@kopa.test',
      'is_team_owner': leader,
      'role_id': 2,
      'plays_matches': plays,
      'created_at': '2026-01-01T12:00:00Z',
      'updated_at': '2026-01-01T12:00:00Z',
    });

MatchDetails _event(
  int id,
  DateTime date, {
  String type = 'MATCH',
  String mode = 'first_come_first_served',
  int? homeScore,
  int? awayScore,
  int? maxSignups,
  bool visible = false,
  List<(int, bool going, bool? selected)> answers = const [],
}) =>
    MatchDetails.fromJson({
      'id': id,
      'type': type,
      'home_team': type == 'MATCH' ? 'Kopa' : null,
      'away_team': type == 'MATCH' ? 'B.93' : null,
      'date': date.toUtc().toIso8601String(),
      'location': '',
      'created_at': '2026-01-01T12:00:00Z',
      'updated_at': '2026-01-01T12:00:00Z',
      'home_team_score': homeScore,
      'away_team_score': awayScore,
      'max_signups': maxSignups,
      'rsvp_selection_mode': mode,
      'lineup_visible': visible,
      'registered_count': answers.where((answer) => answer.$2).length,
      'attendance_details_list': [
        for (final (id, going, selected) in answers)
          {
            'id': id,
            'is_attending': going,
            'is_selected': selected,
            'created_at': '2026-01-01T12:00:00Z',
            'updated_at': '2026-01-01T12:${10 + id}:00Z',
            'user_details': {
              'id': id,
              'name': 'Spiller $id',
              'email': 'p$id@kopa.test',
              'is_team_owner': false,
              'role_id': 2,
              'created_at': '2026-01-01T12:00:00Z',
              'updated_at': '2026-01-01T12:00:00Z',
            },
          },
      ],
    });

void main() {
  final da = AppLocalizationsDa();
  setUpAll(() => initializeDateFormatting('da'));

  group('schedule', () {
    test('an event stays until two hours after it began', () {
      final justBegun = _event(1, _now.subtract(const Duration(minutes: 119)));
      final over = _event(2, _now.subtract(const Duration(hours: 2)));
      final later = _event(3, _now.add(const Duration(days: 9)));
      final played = _event(4, _now.add(const Duration(hours: 1)),
          homeScore: 1, awayScore: 0);
      final events = [later, played, over, justBegun];

      expect(upcomingEvents(events, _now).map((e) => e.id), [1, 3]);
      expect(matchesMissingResult(events, _now).map((e) => e.id), [2]);
    });

    test('trainings never miss a result', () {
      final training =
          _event(1, _now.subtract(const Duration(days: 1)), type: 'TRAINING');
      expect(matchesMissingResult([training], _now), isEmpty);
    });

    test('weeks start today and reach the last event', () {
      final weeks = homeWeeks([
        _event(1, _now.add(const Duration(days: 1))),
        _event(2, _now.add(const Duration(days: 14))),
      ], _now);

      expect(weeks, hasLength(3));
      expect(weeks.first.first, DateTime(2026, 12, 22));
      expect(weeks.first.last, DateTime(2026, 12, 28));
      expect(weeks.last.contains(DateTime(2027, 1, 5, 19)), isTrue);
      expect(homeWeeks(const [], _now), hasLength(1));
    });

    test('days stay whole when the clocks change', () {
      final from = DateTime(2026, 10, 22, 12);
      final days = homeWeeks([_event(1, from)], from).single.days;
      expect(days.map((day) => day.hour), everyElement(0));
      expect(days.map((day) => day.day), [22, 23, 24, 25, 26, 27, 28]);
    });
  });

  group('answer', () {
    final date = _now.add(const Duration(days: 4));

    test('waiting shows the place in the queue', () {
      final match = _event(1, date, maxSignups: 1, answers: [
        (2, true, true),
        (3, true, null),
        (1, true, null),
      ]);
      final answer = MatchAnswer.of(match, 1);
      expect(answer.queuePosition, 1);
      expect(answer.isFull, isTrue);
      expect(MatchTeam(match: match, me: _user(1)).players.map((p) => p.name),
          ['Spiller 2']);
    });

    test('a full team is full for who has not answered', () {
      final match = _event(1, date, maxSignups: 1, answers: [(2, true, true)]);
      final answer = MatchAnswer.of(match, 1);
      expect(answer.status, MatchRsvpStatus.pending);
      expect(answer.isFull, isTrue);
      expect(answer.queuePosition, isNull);
    });

    for (final mode in ['team_leader_selection', 'squad_selection']) {
      test('nobody is picked for a training: $mode', () {
        final training = _event(1, date,
            type: 'TRAINING', mode: mode, answers: [(1, true, null)]);
        final answer = MatchAnswer.of(training, 1);
        expect(answer.status, MatchRsvpStatus.attending);
        expect(answer.coachPicks, isFalse);
        expect(
            MatchAnswer.of(_event(1, date, mode: mode), 1).coachPicks, isTrue);
      });
    }

    test('the user comes first among who is in', () {
      final match =
          _event(1, date, answers: [(2, true, true), (1, true, true)]);
      expect(MatchTeam(match: match, me: _user(1)).players.map((p) => p.name),
          ['Spiller 1', 'Spiller 2']);
    });

    test('a squad is everybody but who said no, until the team is shown', () {
      final squad = [_user(1), _user(2), _user(3), _user(4, plays: false)];
      List<String> names(MatchDetails match, UserDetails user) => [
            for (final player
                in MatchTeam(match: match, me: user, squad: squad).players)
              player.name
          ];
      final open =
          _event(1, date, mode: 'squad_selection', answers: [(3, false, null)]);
      expect(names(open, _user(1)), ['Spiller 1', 'Spiller 2']);

      final picked =
          _event(1, date, mode: 'squad_selection', answers: [(2, true, true)]);
      expect(names(picked, _user(1)), hasLength(3));
      expect(names(picked, _user(1, leader: true)), ['Spiller 2']);
      final shown = _event(1, date,
          mode: 'squad_selection', visible: true, answers: [(2, true, true)]);
      expect(names(shown, _user(1)), ['Spiller 2']);
    });

    test('a leader who does not play is only asked about trainings', () {
      final leader = _user(1, leader: true, plays: false);
      expect(MatchTeam(match: _event(1, date), me: leader).canAnswer, isFalse);
      expect(
          MatchTeam(match: _event(1, date, type: 'TRAINING'), me: leader)
              .canAnswer,
          isTrue);
    });
  });

  group('waiting for you', () {
    List<HomeTask> tasks(UserDetails user, {int results = 1, int joins = 1}) =>
        homeTasksFor(
          da,
          user: user,
          missingResults: [for (var i = 0; i < results; i++) _event(i, _now)],
          fineBox: null,
          pendingJoinRequests: joins,
          onEnterResult: (_) {},
          onPay: () {},
          onJoinRequests: () {},
        );

    test('is for leaders only', () {
      expect(tasks(_user(1)), isEmpty);
      expect(tasks(_user(1, leader: true)), hasLength(2));
    });

    test('has only what applies, and at most three results', () {
      expect(tasks(_user(1, leader: true), results: 0, joins: 0), isEmpty);
      expect(tasks(_user(1, leader: true), results: 5, joins: 0), hasLength(3));
    });
  });

  group('statistics', () {
    test('a rank is shared by who has the same number', () {
      const goals = {1: 3, 2: 6, 3: 3};
      expect(TeamRank.of(1, goals)!.label(da), 'Delt nr. 2 på holdet');
      expect(TeamRank.of(2, goals)!.label(da), 'Nr. 1 på holdet');
      expect(TeamRank.of(9, goals), isNull);
    });

    test('numbers follow the language', () {
      expect(signedNumber(da, 18.5), '+18,5');
      expect(signedNumber(AppLocalizationsEn(), -3), '-3');
      expect(signedNumber(da, 0), '0');
    });

    test('a long season shows the latest nine matches but counts all', () {
      final log = [
        for (var i = 0; i < 30; i++)
          MatchLogEntry(
            eventId: i,
            date: _now,
            ownScore: 1,
            opponentScore: 0,
            players: [
              if (i != 29) MatchLogPlayer(userId: 1, votes: i == 0 ? 2 : 0),
            ],
          ),
      ];
      final statistics = HomeStatistics.of(
        userId: 1,
        statistics: StatisticsResponse.fromJson(const {
          'player': {'name': 'A', 'goals_scored': 0},
          'club': <String, dynamic>{},
        }),
        matchLog: log,
        inForm: null,
      );
      expect(statistics.played, hasLength(HomeStatistics.maxMatchesShown));
      expect(statistics.played.last, isFalse);
      expect(statistics.matches, 29);
      expect(statistics.teamMatches, 30);
      expect(statistics.votes, 2);
      expect(statistics.form, isNull);
      expect(statistics.goalsRank, isNull);
    });
  });
}
