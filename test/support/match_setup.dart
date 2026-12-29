import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';

import '../ui_contract/support/fake_backend.dart';

const _stamp = '2025-01-01T12:00:00Z';

/// Player ids in a [MatchSetup]. The signed-in user is always Mads.
const mads = 1,
    sofie = 2,
    jonas = 3,
    ahmed = 4,
    lise = 5,
    peter = 6,
    emil = 7,
    bo = 8,
    kim = 9,
    nana = 10;

const _players = {
  mads: ('Mads Testesen', 'midfield'),
  sofie: ('Sofie Holdleder', 'centre_back'),
  jonas: ('Jonas Kasserer', 'goalkeeper'),
  ahmed: ('Ahmed Angriber', 'striker'),
  lise: ('Lise Libero', 'back_wingback'),
  peter: ('Peter Playmaker', 'attacking_midfield'),
  emil: ('Emil Vestergaard', 'midfield'),
  bo: ('Bo Bertelsen', 'midfield'),
  kim: ('Kim Kristensen', 'striker'),
  nana: ('Nana Nielsen', 'centre_back'),
};

/// One upcoming match in a squad of ten, in any of the team's setups, as the
/// server would send it. Behaves like the server too: what the app changes is
/// there the next time it asks.
class MatchSetup {
  final String mode;

  /// Who said yes, in that order, and whether they are picked.
  final Map<int, bool?> going;
  final Set<int> declined;
  bool isVisible;
  final int? maxSignups;
  final Map<int, int> slots;
  final bool isLeader;

  /// Mads leads the team without playing matches.
  final bool playsMatches;
  final List<Map<String, dynamic>> loanPlayers;
  final String? notes;
  final Duration startsIn;
  final bool isTraining;
  final String? category;
  final DateTime? nudgedAt;

  /// A change the server refuses: "PATCH /match/lineup_visibility".
  final Set<String> failing = {};

  /// The changes the app sent, e.g. "pick 3", "unpick 4", "show", "nudge".
  final List<String> changes = [];

  MatchSetup(
    this.mode, {
    Map<int, bool?> going = const {},
    this.declined = const {nana},
    this.isVisible = false,
    this.maxSignups,
    this.slots = const {},
    this.isLeader = false,
    this.playsMatches = true,
    this.loanPlayers = const [],
    this.notes,
    this.startsIn = const Duration(days: 4),
    this.isTraining = false,
    this.category,
    this.nudgedAt,
  }) : going = {...going};

  /// "Først til mølle".
  static const firstCome = MatchDetails.firstComeFirstServed;

  /// "Holdlederen vælger".
  static const leaderPicks = MatchDetails.teamLeaderSelection;

  /// "Træneren udtager".
  static const coachPicks = MatchDetails.squadSelection;

  Map<String, dynamic> _user(int id) => {
        'id': id,
        'name': _players[id]!.$1,
        'email': 'user$id@kopa.test',
        'is_team_owner': id == mads && isLeader,
        'plays_matches': id != mads || playsMatches,
        'role_id': 2,
        'position': _players[id]!.$2,
        'created_at': _stamp,
        'updated_at': _stamp,
        'onboarding_state': {'status': 'complete'},
      };

  Map<String, dynamic> _attendance(int id, int order) {
    final at = '2025-01-01T12:00:${'$order'.padLeft(2, '0')}Z';
    return {
      'id': id,
      'user_details': _user(id),
      'is_attending': going.containsKey(id),
      'is_selected': going[id],
      'lineup_slot': slots[id],
      'created_at': at,
      'updated_at': at,
    };
  }

  Map<String, dynamic> get json => {
        'id': 104,
        'type': isTraining ? 'TRAINING' : 'MATCH',
        'home_team': 'Kopa FC',
        'away_team': 'B.93',
        'date': DateTime.now().add(startsIn).toUtc().toIso8601String(),
        'meeting_time': isTraining ? null : '18:15',
        'location': 'Fælledparken, bane 3',
        'category': category,
        'notes': notes,
        'created_at': _stamp,
        'updated_at': _stamp,
        'is_home_team': true,
        'is_current_user_registered': going.containsKey(mads),
        'is_current_user_attending': going.containsKey(mads)
            ? true
            : declined.contains(mads)
                ? false
                : null,
        'is_current_user_selected': going[mads],
        'team_player_count': 7,
        'rsvp_selection_mode': mode,
        'max_signups': maxSignups,
        'signup_nudged_at': nudgedAt?.toUtc().toIso8601String(),
        'formation': '2-3-1',
        'lineup_visible': isVisible,
        'external_player_details_list': loanPlayers,
        'attendance_details_list': [
          for (final (order, id) in [...going.keys, ...declined].indexed)
            _attendance(id, order),
        ],
      };

  MatchDetails get match => MatchDetails.fromJson(json);

  List<UserDetails> get squad =>
      [for (final id in _players.keys) UserDetails.fromJson(_user(id))];

  UserDetails get me => squad.first;

  void install(FakeBackend backend) {
    Object change(http.Request request, String path, void Function() apply) {
      if (failing.contains('${request.method} $path')) {
        return http.Response('{}', 500);
      }
      apply();
      return {'match': json};
    }

    backend
      ..get('/match/:id', (_) => {'match': json})
      ..get(
          '/user/all',
          (_) => {
                'users': [for (final id in _players.keys) _user(id)],
              })
      ..get(
          '/match/:id/tasks',
          (_) => {
                'tasks': [
                  for (final (index, (name, id)) in [
                    ('Vasketøj', mads),
                    ('Øl', jonas),
                  ].indexed)
                    {
                      'id': index + 1,
                      'name': name,
                      'kind': 'recurring',
                      'assignee': {'id': id, 'name': _players[id]!.$1},
                      'is_automatic': true,
                      'is_completed': false,
                      'up_next': <dynamic>[],
                    },
                ],
              })
      ..patch('/match/attendance_selection', (request) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final id = body['user_id'] as int;
        final isPicked = body['is_selected'] as bool;
        if (mode == leaderPicks && !going.containsKey(id)) {
          return http.Response('{"error":"Attendance not found"}', 404);
        }
        if (mode == coachPicks && isPicked && declined.contains(id)) {
          return http.Response('{"error":"opted_out"}', 409);
        }
        return change(request, '/match/attendance_selection', () {
          going[id] = isPicked;
          changes.add('${isPicked ? 'pick' : 'unpick'} $id');
        });
      })
      ..patch('/match/lineup_visibility', (request) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return change(request, '/match/lineup_visibility', () {
          isVisible = body['lineup_visible'] as bool;
          changes.add(isVisible ? 'show' : 'hide');
        });
      })
      ..patch('/match/lineup', (request) {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return change(request, '/match/lineup', () {
          changes.add('line-up ${[
            for (final entry in body['lineup'] as List)
              '${entry['user_id']}:${entry['lineup_slot'] ?? 'bench'}',
          ].join(' ')}');
        });
      })
      ..post(
        '/match/:id/nudge',
        (request) => failing.contains('POST /match/nudge')
            ? http.Response('{}', 500)
            : {
                'nudged_count': 1,
                'nudged_at': DateTime.now().toUtc().toIso8601String(),
              },
      );
  }
}

/// The same value for every player in [ids].
Map<int, bool?> all(Iterable<int> ids, [bool? isPicked = true]) =>
    {for (final id in ids) id: isPicked};

/// Seven players: one goalkeeper, two defenders, three midfielders and an
/// attacker.
const seven = [jonas, sofie, lise, emil, peter, bo, ahmed];
const sevenSlots = {
  jonas: 0,
  sofie: 1,
  lise: 2,
  emil: 3,
  bo: 4,
  peter: 5,
  ahmed: 6,
};
