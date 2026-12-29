import 'package:http/http.dart' as http;
import 'package:kopa/repository/match_repository.dart';

import 'fake_backend.dart';
import 'test_roles.dart';

/// A small, fixed team that every screen contract runs against: a squad of
/// six, a few matches around today, a fine box with fines, one season and a
/// pending join request.
///
/// Event dates are relative to today (the app reads the real clock) and set
/// in local time, so times read the same in any time zone.
void seedDefaultFixtures(FakeBackend backend, TestRole role) {
  // The match list is cached across the isolate; start every test cold.
  MatchRepository.invalidateMatchSummaries();

  final squad = _squad(role);
  final matches = _matches(squad);

  backend
    ..get('/user/all', (_) => {'users': squad})
    ..get('/user/:id/profile', (request) {
      final id = int.parse(
          request.url.pathSegments[request.url.pathSegments.length - 2]);
      final player = squad.firstWhere((user) => user['id'] == id);
      return {'profile': _profile(player)};
    })
    ..get('/match', (_) => {'matches': matches})
    ..get('/match/summaries', (_) => {'matches': matches})
    ..get('/match/:id', (request) {
      final id = int.parse(request.url.pathSegments.last);
      final match = matches.where((match) => match['id'] == id);
      return match.isEmpty
          ? http.Response('{"error":"not found"}', 404)
          : {'match': match.single};
    })
    ..get('/match/:id/tasks', (_) => {'tasks': _matchTasks})
    ..get('/statistics/:teamId', (_) => {'statistics': _statistics})
    ..get('/statistics/:teamId/matches', (_) => {'matches': matchLog})
    ..post('/match/:id/nudge',
        (_) => {'nudged_count': 3, 'nudged_at': _at(0, _today.hour)})
    ..post(
        '/fine/users/:id/remind', (_) => {'reminded_at': _at(0, _today.hour)})
    ..get(
        '/teams/:teamId/seasons',
        (_) => {
              'seasons': [_season, _pastSeason]
            })
    ..get('/teams/:teamId/dbu/standings', (_) => {'standings': null})
    ..get(
        '/teams/:teamId/join_requests',
        (_) => {
              'join_requests': [_joinRequest]
            })
    ..get('/fine/types', (_) => {'types': _fineTypes})
    ..get('/fine/fine_box', (_) => {'fine_box': _fineBox(squad)});
}

final _today = DateTime.now();

/// An ISO timestamp [days] from today at [hour]:[minute] local time.
String _at(int days, int hour, [int minute = 0]) => DateTime(
      _today.year,
      _today.month,
      _today.day + days,
      hour,
      minute,
    ).toUtc().toIso8601String();

const _stamp = '2025-01-01T12:00:00Z';

const _teamJson = {
  'id': 10,
  'title': 'Kopa FC',
  'player_count': 7,
  'rsvp_selection_mode': 'first_come_first_served',
  'created_at': _stamp,
  'updated_at': _stamp,
};

Map<String, dynamic> _user(
  int id,
  String name, {
  bool leader = false,
  bool fineAdmin = false,
  bool admin = false,
  String? position,
}) =>
    {
      'id': id,
      'name': name,
      'email': 'user$id@kopa.test',
      'is_team_owner': leader,
      'is_fine_admin': fineAdmin,
      'is_admin': admin,
      'role_id': 2,
      'position': position,
      'created_at': _stamp,
      'updated_at': _stamp,
      'team_details': _teamJson,
      'onboarding_state': {'status': 'complete'},
    };

/// The signed-in user is always id 1, with the role under test. There is
/// always one other leader and one other fine admin, so screens that list
/// roles have something to show for every role.
List<Map<String, dynamic>> _squad(TestRole role) => [
      _user(
        TestRole.userId,
        'Mads Testesen',
        leader: role == TestRole.teamLeader,
        fineAdmin: role == TestRole.fineAdmin,
        admin: role == TestRole.admin,
        position: 'midfield',
      ),
      _user(2, 'Sofie Holdleder', leader: true, position: 'centre_back'),
      _user(3, 'Jonas Kasserer', fineAdmin: true, position: 'goalkeeper'),
      _user(4, 'Ahmed Angriber', position: 'striker'),
      _user(5, 'Lise Libero', position: 'back_wingback'),
      _user(6, 'Peter Playmaker', position: 'attacking_midfield'),
    ];

Map<String, dynamic> _attendance(
  int id,
  Map<String, dynamic> user, {
  required bool attending,
}) =>
    {
      'id': id,
      'user_details': user,
      'is_attending': attending,
      'is_selected': attending,
      'created_at': _stamp,
      'updated_at': _stamp,
    };

List<Map<String, dynamic>> _matches(List<Map<String, dynamic>> squad) {
  Map<String, dynamic> event({
    required int id,
    required String type,
    required String date,
    String? meetingTime,
    String? away,
    int? homeScore,
    int? awayScore,
    bool? meAttending,
    List<Map<String, dynamic>> attendance = const [],
  }) =>
      {
        'id': id,
        'type': type,
        'home_team': 'Kopa FC',
        'away_team': away,
        'date': date,
        'meeting_time': meetingTime,
        'location': 'Fælledparken, bane 3',
        'notes': null,
        'created_at': _stamp,
        'updated_at': _stamp,
        'home_team_score': homeScore,
        'away_team_score': awayScore,
        'is_home_team': true,
        'is_current_user_registered': meAttending != null,
        'is_current_user_attending': meAttending,
        'is_current_user_selected': meAttending,
        'registered_count':
            attendance.where((row) => row['is_attending'] == true).length,
        'unavailable_count':
            attendance.where((row) => row['is_attending'] == false).length,
        'team_player_count': 7,
        'rsvp_selection_mode': 'first_come_first_served',
        'formation': '2-3-1',
        'lineup_visible': false,
        'attendance_details_list': attendance,
      };

  final attendance = [
    _attendance(1, squad[1], attending: true),
    _attendance(2, squad[2], attending: true),
    _attendance(3, squad[3], attending: false),
  ];

  return [
    // Played and scored.
    event(
      id: 101,
      type: 'MATCH',
      date: _at(-7, 19),
      away: 'Frederiksberg BK',
      homeScore: 3,
      awayScore: 1,
      meAttending: true,
      attendance: attendance,
    ),
    // Played, result still missing: leaders are asked to enter it.
    event(
      id: 102,
      type: 'MATCH',
      date: _at(-2, 19),
      away: 'Vanløse IF',
      meAttending: true,
      attendance: attendance,
    ),
    // Next up: a training the user hasn't answered.
    event(
      id: 103,
      type: 'TRAINING',
      date: _at(1, 18, 30),
      attendance: attendance,
    ),
    // An upcoming match the user has accepted.
    event(
      id: 104,
      type: 'MATCH',
      date: _at(4, 19),
      meetingTime: '18:15',
      away: 'B.93',
      meAttending: true,
      attendance: attendance,
    ),
  ];
}

Map<String, dynamic> _profile(Map<String, dynamic> player) => {
      'player': player,
      'bio': {'age': 27, 'position': player['position']},
      'match_history': [
        {
          'event_id': 101,
          'home_team': 'Kopa FC',
          'away_team': 'Frederiksberg BK',
          'opponent_name': 'Frederiksberg BK',
          'home_team_score': 3,
          'away_team_score': 1,
          'team_score': 3,
          'opponent_score': 1,
          'is_home_team': true,
          'season_name': 'Efterår 2026',
          'date': _at(-7, 19),
          'participated': true,
          'rating': 7.5,
          'scored': true,
          'assisted': false,
          'goals_count': 1,
          'assists_count': 0,
          'yellow_cards_count': 0,
          'red_cards_count': 0,
          'player_of_the_match': false,
        },
      ],
      'fine_overview': {'owed_amount': 25, 'fines': <dynamic>[]},
      'player_plus_summary': {
        'matches_played': 8,
        'goals_scored': 4,
        'assists': 3,
        'points_average': 7.1,
        'vote_count': 12,
      },
    };

const _matchTasks = [
  {
    'id': 1,
    'name': 'Vask trøjer',
    'kind': 'recurring',
    'assignee': {'id': 4, 'name': 'Ahmed Angriber'},
    'is_automatic': true,
    'is_completed': false,
    'up_next': [
      {'id': 5, 'name': 'Lise Libero'},
    ],
  },
];

const _fineTypes = [
  {
    'id': 1,
    'title': 'For sent til træning',
    'default_amount': 25,
    'created_at': _stamp,
    'updated_at': _stamp,
  },
  {
    'id': 2,
    'title': 'Glemt udstyr',
    'default_amount': 50,
    'created_at': _stamp,
    'updated_at': _stamp,
  },
  {
    'id': 3,
    'title': 'Rødt kort',
    'default_amount': 100,
    'created_at': _stamp,
    'updated_at': _stamp,
  },
];

Map<String, dynamic> _fine(int id, int typeIndex, {required bool paid}) => {
      'id': id,
      'fine_type_details': _fineTypes[typeIndex],
      'owed_amount': _fineTypes[typeIndex]['default_amount'],
      'has_been_paid': paid,
      'note': null,
      'created_at': _at(-id, 12),
      'updated_at': _at(-id, 12),
    };

Map<String, dynamic> _fineBox(List<Map<String, dynamic>> squad) => {
      'id': 1,
      'mobilepay_box_id': null,
      'current_amount': 150,
      'total_owed_amount': 175,
      'user_fine_details': [
        {
          'id': 1,
          'user_details': squad[0],
          'fine_details_list': [
            _fine(1, 0, paid: false),
            _fine(2, 1, paid: true),
          ],
        },
        {
          'id': 2,
          'user_details': squad[3],
          'fine_details_list': [
            _fine(3, 2, paid: false),
            _fine(4, 1, paid: false),
          ],
        },
        {
          'id': 3,
          'user_details': squad[4],
          'fine_details_list': [_fine(5, 0, paid: true)],
        },
      ],
      'withdrawals': <dynamic>[],
      'created_at': _stamp,
      'updated_at': _stamp,
    };

/// Twelve finished matches, oldest first, so lists that show the latest ten
/// have something to leave out. User 1 is in all but two of them.
final matchLog = [
  for (var i = 0; i < 12; i++)
    {
      'event_id': 900 + i,
      'date': _at(-7 * (13 - i), 19),
      'opponent': 'Modstander ${i + 1}',
      'own_score': const [2, 1, 3, 0, 4, 2, 1, 2, 5, 0, 3, 2][i],
      'opponent_score': const [1, 1, 0, 2, 1, 2, 0, 3, 1, 0, 2, 1][i],
      'players': [
        for (final id in [if (i != 3 && i != 7) 1, 2, 3, 4])
          {
            'user_id': id,
            'goals': (i + id) % 3 == 0 ? 1 : 0,
            'assists': (i + id) % 4 == 0 ? 1 : 0,
            'votes': (i + id) % 5,
            'player_of_the_match': i % 4 + 1 == id,
            'yellow': i == 5 && id == 1 ? 1 : 0,
            'red': 0,
          },
      ],
    },
];

const _statistics = {
  'player': {
    'name': 'Mads Testesen',
    'matches_played': 8,
    'training_attendance_percentage': 75,
    'goals_scored': 4,
    'assists': 3,
    'yellow_cards': 1,
    'red_cards': 0,
    'fines_total': 75,
  },
  'club': {
    'wins': 5,
    'draws': 2,
    'losses': 1,
    'goals_for': 21,
    'goals_against': 9,
    'last_five_matches_form': [1, 1, 0, -1, 1],
  },
  'in_form_rows': <dynamic>[],
  'leaderboards': <String, dynamic>{},
  'team_metrics': {
    'team_average_points': 6.4,
    'team_form': [1, 1, 0, -1, 1],
    'goals_scored': 21,
    'goals_conceded': 9,
  },
};

final _season = {
  'id': 1,
  'team_id': 10,
  'name': 'Efterår 2026',
  'starts_on': DateTime(_today.year, _today.month - 2, 1)
      .toIso8601String()
      .substring(0, 10),
  'ends_on': DateTime(_today.year, _today.month + 3, 1)
      .toIso8601String()
      .substring(0, 10),
  'is_active': true,
};

const _pastSeason = {
  'id': 0,
  'team_id': 10,
  'name': 'Forår 2026',
  'starts_on': '2026-02-01',
  'ends_on': '2026-06-30',
  'is_active': false,
};

final _joinRequest = {
  'id': 77,
  'user_name': 'Nikolaj Nybegynder',
  'is_team_leader': false,
  'inserted_at': _at(-1, 9),
};
