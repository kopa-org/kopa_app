import 'fake_backend.dart';

/// In-form tables, matches and rules, and a match log of any length, for the
/// statistics screens. The signed-in user (id 1) is number four.
void seedInFormFixtures(FakeBackend backend) => backend
  ..get('/player_plus/in_form/leaderboard', (request) {
    final position = request.url.queryParameters['position'];
    return {
      'in_form_leaderboard': {
        'period': request.url.queryParameters['period'],
        'position': position,
        'rows': [
          for (final row in _rows)
            if (position == null || row['position'] == position) row,
        ],
      },
    };
  })
  ..get('/player_plus/in_form/player/:id', (_) => {'in_form_player': _player})
  ..get(
    '/player_plus/in_form/points_system',
    (_) => {'in_form_points_system': _pointsSystem},
  );

/// [count] finished matches a week apart, oldest first, the latest a week
/// ago. User 1 misses every fifth; [change] can replace one of them.
List<Map<String, dynamic>> matchLogOf(
  int count, {
  Map<String, dynamic> Function(int index, Map<String, dynamic> match)? change,
}) {
  final now = DateTime.now();
  return [
    for (var i = 0; i < count; i++)
      () {
        final match = {
          'event_id': 1000 + i,
          'date': DateTime(now.year, now.month, now.day - 7 * (count - i), 19)
              .toUtc()
              .toIso8601String(),
          'opponent': 'Modstander ${i + 1}',
          'own_score': const [3, 1, 4, 1, 3, 1, 2, 5, 3][i % 9],
          'opponent_score': const [0, 1, 2, 3, 1, 2, 2, 2, 1][i % 9],
          'players': [
            for (final id in [if (i % 5 != 3) 1, 2, 3, 4, if (i.isEven) 6])
              {
                'user_id': id,
                'goals': id == 4 ? i % 3 : (id == 1 && i % 4 == 2 ? 1 : 0),
                'assists': id == 6 || (id == 1 && i % 6 == 0) ? 1 : 0,
                'votes': (i + id) % 4,
                'player_of_the_match': id == const [1, 4, 6, 4][i % 4],
                'yellow': i == 5 && id < 3 ? 1 : 0,
                'red': i == 7 && id == 4 ? 1 : 0,
              },
          ],
        };
        return change?.call(i, match) ?? match;
      }(),
  ];
}

Map<String, dynamic> _row(
  int rank,
  int id,
  String name,
  String? position,
  double total,
  double latest,
) =>
    {
      'rank': rank,
      'user_id': id,
      'user_name': name,
      'position': position,
      'rank_change': id == 1 ? 0 : 1,
      'latest_round': latest,
      'points_to_first': 141.5 - total,
      'total': total,
    };

final _rows = [
  _row(1, 4, 'Ahmed Angriber', 'striker', 141.5, 23),
  _row(2, 6, 'Peter Playmaker', 'attacking_midfield', 122, 14.5),
  _row(3, 2, 'Sofie Holdleder', 'centre_back', 108.5, 11.5),
  _row(4, 1, 'Mads Testesen', 'midfield', 104, 18.5),
  _row(5, 3, 'Jonas Kasserer', 'goalkeeper', 81.5, -3),
  _row(6, 5, 'Lise Libero', 'back_wingback', 66.5, 0),
];

Map<String, dynamic> _entry(
  int id,
  String category,
  String description,
  num value,
) =>
    {
      'id': id,
      'event_id': 911,
      'rule': 'rule_$id',
      'category': category,
      'description': description,
      'value': value,
      'awarded_on': '2026-12-15',
    };

Map<String, dynamic> _match(
  int id,
  String date,
  String opponent,
  int own,
  int other,
  num total, {
  bool home = true,
  List<Map<String, dynamic>> entries = const [],
}) =>
    {
      'event_id': id,
      'date': date,
      'opponent': opponent,
      'is_home_team': home,
      'team_goals': own,
      'opponent_goals': other,
      'result': own > other ? 'win' : (own == other ? 'draw' : 'loss'),
      'position': 'midfield',
      'stats': {'position': 'midfield'},
      'override': <String, dynamic>{},
      'total': total,
      'entries': entries,
    };

final _player = {
  'user_id': 1,
  'period': 'current_season',
  'total': 104,
  'can_edit_position': true,
  'can_edit_match_data': false,
  'matches': [
    _match(911, '2026-12-15T18:00:00Z', 'Frederiksberg BK', 3, 1, 18.5,
        entries: [
          _entry(1, 'offensive', 'Scoring', 5),
          _entry(2, 'offensive', 'Afgørende scoring', 2),
          _entry(3, 'defensive', 'Modstander scorede', -1),
          _entry(4, 'team_result', 'Vundet kamp', 3),
          _entry(5, 'team_result', 'Holdet scorede x3', 4.5),
          _entry(6, 'team_result', 'Måldifference x2', 2),
          _entry(7, 'participation', 'Spillet kamp', 1.5),
          _entry(8, 'participation', 'Stemme', 1.5),
        ]),
    _match(910, '2026-12-06T18:00:00Z', 'Ryvang FC', 5, 2, 31, home: false),
    _match(909, '2026-11-22T18:00:00Z', 'Nørrebro United', 2, 2, 4.5),
    _match(908, '2026-11-15T18:00:00Z', 'Østerbro IF', 1, 2, -3, home: false),
  ],
  'bonuses': [
    {
      ..._entry(9, 'bonus', 'Flest stemmer i måneden', 10),
      'event_id': null,
    },
  ],
  'entries': <dynamic>[],
};

final _pointsSystem = {
  'positions': [
    for (final position in const ['goalkeeper', 'centre_back', 'midfield'])
      {
        'position': position,
        'rules': [
          for (final (category, label, value) in const [
            ('offensive', 'Scoring', 5),
            ('offensive', 'Assist', 3),
            ('offensive', 'Selvmål', -3),
            ('defensive', 'Clean sheet', 4),
            ('defensive', 'Modstander scorer (pr. mål)', -1),
            ('team_result', 'Vundet kamp', 3),
            ('team_result', 'Holdet scorer (pr. mål)', 1.5),
            ('discipline', 'Gult kort', -3),
            ('participation', 'Stemme for kampens spiller (pr. stemme)', 1.5),
          ])
            {
              'rule': label,
              'label': label,
              'value': value,
              'category': category,
            },
        ],
      },
  ],
};
