// A played match, and the flow for entering the result and what follows.
// See test/ui_contract/README.md.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/repository/match_repository.dart';

import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/screen_contract.dart';
import 'support/test_roles.dart';

/// Answers what the flow saves.
void _saves(FakeBackend backend, TestRole role) {
  backend
    ..patch('/match/score', (_) => {'id': 102})
    ..post(
        '/match/event',
        (request) => {
              'ids': [
                for (final (index, _)
                    in (jsonDecode(request.body) as List).indexed)
                  500 + index,
              ],
            })
    ..post('/match/matchpoll', (_) => http.Response('{"id": 9}', 201));
}

Finder _key(String name) => find.byKey(ValueKey('after-match-$name'));

/// Opens the flow for match 102, which has no result yet.
Future<void> _open(WidgetTester tester) async {
  final match = await MatchRepository.getMatch(102);
  unawaited(showMatchScoreSheet(
    context: tester.element(find.byType(Scaffold).first),
    homeTeam: match.homeTeam,
    awayTeam: match.awayTeam,
    match: match,
    onSave: (home, away) =>
        MatchRepository.updateMatchScore(match.id, home, away),
  ));
  await settle(tester, duration: const Duration(seconds: 1));
}

Future<void> _toGoals(WidgetTester tester) async {
  await _open(tester);
  await tapAndSettle(tester, _key('home-plus'));
  await tapAndSettle(tester, _key('save-score'));
}

Future<void> _toVote(WidgetTester tester) async {
  await _toGoals(tester);
  await tapAndSettle(tester, _key('player-2'));
  await tapAndSettle(tester, _key('player-3'));
  await tapAndSettle(tester, _key('save-goals'));
  await tapAndSettle(tester, _key('player-2'));
}

UiControl _control(String key, {Set<TestRole> roles = allRoles}) =>
    UiControl(key, () => _key(key), roles: roles);

void main() {
  setUpScreenContracts();

  // Everybody may fill in what happened and hold the vote, by decision
  // (README "Role decisions").
  testScreenContract(ScreenContract(
    name: 'match_played',
    location: AppRouter.matchDetailsPath(101),
    controls: [
      UiControl('back', () => find.byTooltip(da.uiBack), roles: allRoles),
      UiControl(
        'match actions menu',
        () => find.byKey(const ValueKey('match-actions-menu')),
        roles: allRoles,
      ),
      UiControl(
        'choose player of the match',
        () => find.byKey(const ValueKey('match-poll-create')),
        roles: allRoles,
      ),
      UiControl(
        'add event',
        () => find.text(da.matchEventAddAction),
        roles: allRoles,
        scrollIntoView: true,
      ),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'after_match_score',
    location: AppRouter.match,
    fixtures: _saves,
    open: (tester, _) => _open(tester),
    controls: [
      _control('leading'),
      _control('home-minus'),
      _control('home-plus'),
      _control('away-minus'),
      _control('away-plus'),
      _control('save-score'),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'after_match_goals',
    location: AppRouter.match,
    fixtures: _saves,
    open: (tester, _) => _toGoals(tester),
    controls: [
      _control('leading'),
      _control('player-2'),
      _control('player-3'),
      _control('save-goals'),
      // Jonas and Sofie signed up; Ahmed said no.
      _control('player-4', roles: const {}),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'after_match_vote',
    location: AppRouter.match,
    fixtures: _saves,
    open: (tester, _) => _toVote(tester),
    controls: [
      _control('leading'),
      _control('player-2'),
      _control('skip-vote'),
      _control('save-vote'),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'after_match_finish',
    location: AppRouter.match,
    fixtures: _saves,
    open: (tester, _) async {
      await _toVote(tester);
      await tapAndSettle(tester, _key('save-vote'));
    },
    controls: [
      _control('leading'),
      _control('fines', roles: fineManagers),
      _control('done'),
    ],
  ));
}
