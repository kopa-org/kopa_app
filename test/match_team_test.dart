import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_player.dart';

import 'support/match_setup.dart';

MatchTeam _team(MatchSetup setup) =>
    MatchTeam(match: setup.match, me: setup.me, squad: setup.squad);

List<int?> _ids(List<MatchPlayer> players) =>
    [for (final player in players) player.userId];

void main() {
  group('first come, first served', () {
    test('lists who signed up, me first, and who has not answered', () {
      final team = _team(MatchSetup(
        MatchSetup.firstCome,
        going: all([jonas, sofie, mads]),
      ));
      expect(_ids(team.players), [mads, jonas, sofie]);
      expect(_ids(team.missingAnswer), [ahmed, lise, peter, emil, bo, kim]);
      expect(_ids(team.declined), [nana]);
      expect(team.notPicked, isEmpty);
      expect(team.isFull, isFalse);
      expect(team.status, MatchRsvpStatus.attending);
    });

    test('with all places taken the rest wait in line', () {
      final team = _team(MatchSetup(
        MatchSetup.firstCome,
        going: {...all(seven), kim: null, mads: null},
        maxSignups: 7,
      ));
      expect(_ids(team.players), seven);
      expect(_ids(team.waitlist), [kim, mads]);
      expect(team.queuePosition, 2);
      expect(team.isFull, isTrue);
    });

    test('loan players are in, and take up places', () {
      final team = _team(MatchSetup(
        MatchSetup.firstCome,
        going: all([jonas]),
        maxSignups: 2,
        loanPlayers: [
          {
            'id': 5,
            'event_id': 104,
            'name': 'Lars',
            'created_at': '2025-01-01T12:00:00Z',
            'updated_at': '2025-01-01T12:00:00Z',
          },
        ],
      ));
      expect(team.players.map((player) => player.name),
          ['Jonas Kasserer', 'Lars']);
      expect(team.isFull, isTrue);
    });

    test('somebody left out of a saved line-up is still signed up', () {
      final team = _team(MatchSetup(
        MatchSetup.firstCome,
        going: {jonas: true, mads: false},
      ));
      expect(_ids(team.players), [mads, jonas]);
      expect(team.status, MatchRsvpStatus.attending);
    });
  });

  group('the leader picks', () {
    test('until then everybody who said yes is available', () {
      // A leader who signs up is marked as picked by the server at once.
      final team = _team(MatchSetup(
        MatchSetup.leaderPicks,
        going: {
          mads: true,
          ...all([jonas, bo], null)
        },
        isLeader: true,
      ));
      expect(team.isPicked, isFalse);
      expect(_ids(team.players), [mads, jonas, bo]);
      expect(team.status, MatchRsvpStatus.awaitingSelection);
      expect(team.pickedUserIds, isEmpty);
    });

    for (final isLeader in [true, false]) {
      test('a hidden team is only for the leaders: leader=$isLeader', () {
        final team = _team(MatchSetup(
          MatchSetup.leaderPicks,
          going: {mads: true, jonas: true, bo: false},
          isLeader: isLeader,
        ));
        expect(team.isHidden, isTrue);
        expect(team.showsPicked, isLeader);
        expect(
            _ids(team.players), isLeader ? [mads, jonas] : [mads, jonas, bo]);
        expect(_ids(team.notPicked), isLeader ? [bo] : isEmpty);
        expect(
          team.status,
          isLeader
              ? MatchRsvpStatus.attending
              : MatchRsvpStatus.awaitingSelection,
        );
      });
    }

    test('a shown team tells everybody who was left out', () {
      final team = _team(MatchSetup(
        MatchSetup.leaderPicks,
        going: {jonas: true, mads: null, bo: false},
        isVisible: true,
      ));
      expect(_ids(team.players), [jonas]);
      expect(_ids(team.notPicked), [mads, bo]);
      // Not picked, although the leader never said so explicitly.
      expect(team.status, MatchRsvpStatus.notSelected);
    });

    test('nobody is picked for a training', () {
      final team = _team(MatchSetup(
        MatchSetup.leaderPicks,
        going: {jonas: true, mads: false},
        isTraining: true,
      ));
      expect(team.match.coachPicksTeam, isFalse);
      expect(_ids(team.players), [mads, jonas]);
      expect(team.status, MatchRsvpStatus.attending);
    });
  });

  group('the coach picks from the squad', () {
    test('has no waitlist, even with a signup limit', () {
      final match = MatchSetup(MatchSetup.coachPicks, maxSignups: 5).match;
      expect(match.usesSquadSelection, isTrue);
      expect(match.usesTeamLeaderSelection, isFalse);
      expect(match.usesWaitlist, isFalse);
    });

    test('everybody who did not withdraw can be picked, by line', () {
      final team = _team(MatchSetup(MatchSetup.coachPicks));
      expect(_ids(team.players),
          [mads, jonas, sofie, lise, peter, emil, bo, ahmed, kim]);
      expect(team.missingAnswer, isEmpty);
      expect(_ids(team.declined), [nana]);
      expect(team.status, MatchRsvpStatus.available);
      expect(team.canNudgeAt(DateTime.now()), isFalse);
    });

    test('shows nobody until the squad is loaded, as the team may be hidden',
        () {
      final setup = MatchSetup(MatchSetup.coachPicks, going: all(seven));
      final team = MatchTeam(match: setup.match, me: setup.me, squad: null);
      expect(team.pickable, isEmpty);
      expect(team.players, isEmpty);
    });

    test('a coach who does not play is not picked, counted or asked', () {
      final team = _team(MatchSetup(
        MatchSetup.coachPicks,
        isLeader: true,
        playsMatches: false,
      ));
      expect(_ids(team.pickable), isNot(contains(mads)));
      expect(team.canAnswer, isFalse);
    });
  });

  test('only a leader can nudge, before the start, when others are missing',
      () {
    MatchTeam team({
      bool isLeader = true,
      List<int> going = const [mads],
      Duration startsIn = const Duration(days: 1),
    }) =>
        _team(MatchSetup(
          MatchSetup.firstCome,
          going: all(going),
          isLeader: isLeader,
          startsIn: startsIn,
        ));
    final now = DateTime.now();
    expect(team().canNudgeAt(now), isTrue);
    expect(team(isLeader: false).canNudgeAt(now), isFalse);
    expect(team(startsIn: const Duration(hours: -1)).canNudgeAt(now), isFalse);
    // Only my own answer is missing.
    expect(team(going: [...seven, kim]).canNudgeAt(now), isFalse);
  });

  for (final (mode, selected, isVisible, seesHidden, expected) in [
    ('first_come_first_served', null, false, false, MatchRsvpStatus.attending),
    (
      'team_leader_selection',
      null,
      false,
      false,
      MatchRsvpStatus.awaitingSelection
    ),
    // Picked, but the team is not shown yet.
    (
      'team_leader_selection',
      true,
      false,
      false,
      MatchRsvpStatus.awaitingSelection
    ),
    ('team_leader_selection', true, false, true, MatchRsvpStatus.attending),
    ('team_leader_selection', true, true, false, MatchRsvpStatus.attending),
    (
      'team_leader_selection',
      false,
      false,
      false,
      MatchRsvpStatus.awaitingSelection
    ),
    ('team_leader_selection', false, true, false, MatchRsvpStatus.notSelected),
    // The server notified them when they were picked.
    ('squad_selection', true, false, false, MatchRsvpStatus.attending),
    ('squad_selection', null, false, false, MatchRsvpStatus.available),
    ('squad_selection', false, false, false, MatchRsvpStatus.available),
    ('squad_selection', false, true, false, MatchRsvpStatus.notSelected),
  ]) {
    test(
        '$mode, selected=$selected, shown=$isVisible, leader=$seesHidden '
        'is $expected', () {
      final now = DateTime.now();
      final match = MatchDetails(
        id: 1,
        date: now.add(const Duration(days: 1)),
        location: '',
        createdAt: now,
        updatedAt: now,
        rsvpSelectionMode: mode,
        lineupVisible: isVisible,
        isCurrentUserAttending: true,
        isCurrentUserSelected: selected,
      );
      expect(
        matchRsvpStatusFor(match, 1, seesHiddenTeam: seesHidden),
        expected,
      );
    });
  }
}
