// What happens on a match's page before it is played: the team, picking it,
// reminding the others and the line-up. Runs the whole app against the fake
// backend.
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/match/match_answer_line.dart';
import 'package:kopa/component/match/match_team_row.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/match_setup.dart';
import 'ui_contract/support/app_harness.dart';
import 'ui_contract/support/device_profiles.dart';
import 'ui_contract/support/fixtures.dart';
import 'ui_contract/support/screen_contract.dart';
import 'ui_contract/support/test_roles.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

Future<void> _open(WidgetTester tester, MatchSetup setup) async {
  final role = setup.isLeader ? TestRole.teamLeader : TestRole.player;
  seedDefaultFixtures(backend, role);
  setup.install(backend);
  await pumpKopaApp(
    tester,
    user: role.user,
    device: DeviceProfile.iPhone15,
    location: AppRouter.matchDetailsPath(104),
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await settle(tester, duration: const Duration(milliseconds: 500));
  await tester.tap(finder);
  await settle(tester, duration: const Duration(seconds: 1));
}

void main() {
  setUpScreenContracts();

  testWidgets('a leader picks a team, shows it, and everybody sees it',
      (tester) async {
    final setup = MatchSetup(
      MatchSetup.leaderPicks,
      going: {mads: true, ...all(seven, null)},
      isLeader: true,
    );
    await _open(tester, setup);
    expect(find.text(da.matchAvailableCount(8)), findsOneWidget);
    expect(find.text(da.matchLineupPickFirst), findsOneWidget);

    await _tap(tester, _key('match-pick-team'));
    expect(find.text(da.pickTeamSaveNone), findsOneWidget);
    expect(find.text(da.pickTeamCannot('Kim (mangler svar), Nana (afbud)')),
        findsOneWidget);

    await tester.tap(_key('pick-player-$jonas'));
    await tester.tap(_key('pick-player-$emil'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.byType(PlayerShirt), findsNWidgets(8));
    await tester.tap(find.text(da.pickTeamSave(2)));
    await settle(tester);

    // Shown last, when the whole team is there. The ones left out are told
    // apart from the undecided, who would count as having played, and so is
    // the leader, who was on the team from signing up.
    expect(setup.changes, [
      for (final id in [mads, sofie, lise, peter, bo, ahmed]) 'unpick $id',
      'pick $jonas',
      'pick $emil',
      'show',
    ]);
    expect(find.text(da.matchAnswerNotSelected), findsWidgets);
    expect(find.text(da.matchTeamLeadersOnly), findsNothing);
  });

  testWidgets('a hidden team stays hidden until "Vis for alle"',
      (tester) async {
    final setup = MatchSetup(
      MatchSetup.leaderPicks,
      going: {mads: true, ...all(seven, null)},
      isLeader: true,
    );
    await _open(tester, setup);
    await _tap(tester, _key('match-pick-team'));
    await tester.tap(_key('pick-team-all'));
    await tester.tap(_key('pick-team-visible'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text(da.pickTeamShowOff), findsOneWidget);
    await tester.tap(_key('pick-team-save'));
    await settle(tester);
    expect(setup.changes, isNot(contains('show')));
    expect(find.text(da.matchTeamLeadersOnly), findsOneWidget);

    await _tap(tester, _key('match-show-team'));
    await tester.tap(_key('lineup-visibility-reveal-confirm'));
    await settle(tester);
    expect(setup.changes.last, 'show');
    expect(find.text(da.matchTeamLeadersOnly), findsNothing);
    expect(_key('match-show-team'), findsNothing);
  });

  testWidgets('a failed save keeps the choices and only sends the rest again',
      (tester) async {
    final setup = MatchSetup(
      MatchSetup.leaderPicks,
      going: all(seven, null),
      isLeader: true,
    )..failing.add('PATCH /match/lineup_visibility');
    await _open(tester, setup);
    await _tap(tester, _key('match-pick-team'));
    await tester.tap(_key('pick-player-$jonas'));
    await settle(tester, duration: const Duration(seconds: 1));
    await tester.tap(_key('pick-team-save'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text(da.pickTeamFailed), findsOneWidget);
    expect(find.text(da.pickTeamSave(1)), findsOneWidget);

    setup.failing.clear();
    await tester.tap(_key('pick-team-save'));
    await settle(tester);
    expect(setup.changes, [
      for (final id in [sofie, lise, emil, peter, bo, ahmed]) 'unpick $id',
      'pick $jonas',
      'show',
    ]);
  });

  for (final mode in [MatchSetup.leaderPicks, MatchSetup.coachPicks]) {
    testWidgets('$mode: a player who withdrew meanwhile does not stop the save',
        (tester) async {
      final setup = MatchSetup(
        mode,
        going: mode == MatchSetup.leaderPicks ? all(seven, null) : const {},
        declined: {nana},
        isLeader: true,
      );
      await _open(tester, setup);
      await _tap(tester, _key('match-pick-team'));
      await tester.tap(_key('pick-player-$jonas'));
      await tester.tap(_key('pick-player-$emil'));
      await settle(tester, duration: const Duration(seconds: 1));

      setup.going.remove(jonas);
      setup.declined.add(jonas);
      await tester.tap(_key('pick-team-save'));
      await settle(tester, duration: const Duration(seconds: 1));

      expect(find.text(da.pickTeamWithdrew('Jonas')), findsOneWidget);
      expect(setup.changes, containsAllInOrder(['pick $emil', 'show']));
      expect(setup.changes, isNot(contains('pick $jonas')));
      // Back on the match, which knows about it.
      expect(_key('pick-team-save'), findsNothing);
      await settle(tester);
    });
  }

  testWidgets('players cannot find a hidden team through the tasks',
      (tester) async {
    final setup = MatchSetup(
      MatchSetup.leaderPicks,
      going: {mads: null, ...all(seven)},
    );
    await _open(tester, setup);
    final task = _key('match-task-1');
    await _tap(tester, task);
    expect(find.text(da.matchTasksSelectedTag), findsNothing);
    expect(find.byIcon(CupertinoIcons.xmark), findsNothing);
  });

  testWidgets('leaving the picker with changes asks first', (tester) async {
    final setup = MatchSetup(
      MatchSetup.coachPicks,
      isLeader: true,
    );
    await _open(tester, setup);
    await _tap(tester, _key('match-pick-team'));
    await tester.tap(_key('pick-player-$jonas'));
    await tester.tap(_key('match-editor-close'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text(da.pickTeamUnsaved), findsOneWidget);
    await tester.tap(_key('lineup-unsaved-discard'));
    await settle(tester);
    expect(_key('match-pick-team'), findsOneWidget);
    expect(setup.changes, isEmpty);
  });

  testWidgets('a player sees nothing of a hidden team', (tester) async {
    await _open(
      tester,
      MatchSetup(
        MatchSetup.leaderPicks,
        going: {mads: true, ...all(seven), bo: false},
        slots: sevenSlots,
      ),
    );
    expect(find.text(da.matchAvailableCount(8)), findsOneWidget);
    expect(find.text(da.matchTeamLeadersOnly), findsNothing);
    expect(_key('match-team-rest'), findsNothing);
    expect(_key('match-pick-team'), findsNothing);
    expect(find.text(da.matchLineupWaitingTeam), findsOneWidget);
    // Who has the tasks would give the team away.
    expect(find.text(da.matchTasksWhenPicked), findsNWidgets(2));

    // The line-up cannot be opened either, and says why.
    await tester.tap(_key('match-actions-menu'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(_key('match-visibility-action'), findsNothing);
    await tester.tap(_key('match-edit-lineup-action'));
    await settle(tester, duration: const Duration(milliseconds: 500));
    expect(find.text(da.matchLineupWaitingTeam), findsNWidgets(2));
  });

  testWidgets('saving a line-up leaves nobody who signed up out',
      (tester) async {
    final setup = MatchSetup(
      MatchSetup.firstCome,
      going: {jonas: true, bo: null, mads: null},
      slots: {jonas: 0},
    );
    await _open(tester, setup);
    await tester.tap(_key('match-actions-menu'));
    await settle(tester, duration: const Duration(seconds: 1));
    await tester.tap(_key('match-edit-lineup-action'));
    await settle(tester);
    expect(find.text(da.uiBenchPlayers(2)), findsOneWidget);
    await tester.tap(_key('lineup-save'));
    await settle(tester);
    expect(setup.changes, ['line-up $jonas:0 $bo:bench $mads:bench']);
  });

  group('Skub', () {
    MatchSetup setup({bool isLeader = true, DateTime? nudgedAt}) => MatchSetup(
          MatchSetup.firstCome,
          going: all(seven),
          isLeader: isLeader,
          nudgedAt: nudgedAt,
        );

    testWidgets('reminds once and says so', (tester) async {
      await _open(tester, setup());
      await _tap(tester, _key('match-nudge'));
      expect(find.text(da.matchTeamNudged), findsOneWidget);
      await tester.tap(_key('match-nudge'));
      await settle(tester, duration: const Duration(seconds: 1));
      expect(
        backend.requests.where((r) => r == 'POST /match/104/nudge'),
        hasLength(1),
      );
    });

    testWidgets('tells when it failed and can be tried again', (tester) async {
      await _open(tester, setup()..failing.add('POST /match/nudge'));
      await _tap(tester, _key('match-nudge'));
      expect(find.text(da.matchTeamNudgeFailed), findsOneWidget);
      expect(find.text(da.matchTeamNudge), findsOneWidget);
    });

    testWidgets('rests for six hours', (tester) async {
      final now = DateTime.now();
      await _open(
        tester,
        setup(nudgedAt: now.subtract(const Duration(hours: 5))),
      );
      expect(find.text(da.matchTeamNudged), findsOneWidget);
    });

    testWidgets('is back after six hours', (tester) async {
      final now = DateTime.now();
      await _open(
        tester,
        setup(nudgedAt: now.subtract(const Duration(hours: 7))),
      );
      expect(find.text(da.matchTeamNudge), findsOneWidget);
    });

    testWidgets('is not for players', (tester) async {
      await _open(tester, setup(isLeader: false));
      expect(_key('match-team-missing'), findsOneWidget);
      expect(_key('match-nudge'), findsNothing);
    });
  });

  testWidgets('a row of circles lists the names', (tester) async {
    await _open(tester, MatchSetup(MatchSetup.firstCome, going: all(seven)));
    await _tap(tester, _key('match-team-declined'));
    expect(find.text('Nana Nielsen'), findsOneWidget);
  });

  testWidgets('the title and the count are at each end of the card',
      (tester) async {
    await _open(tester, MatchSetup(MatchSetup.firstCome, going: all(seven)));
    final section = tester.getRect(_key('match-team-section'));
    expect(tester.getRect(find.text(da.matchTeamTitle)).left, section.left + 4);
    expect(
      tester.getRect(_key('match-team-count')).right,
      closeTo(section.right - 4, .5),
    );
  });

  testWidgets('a full match offers the waitlist', (tester) async {
    await _open(
      tester,
      MatchSetup(
        MatchSetup.firstCome,
        going: {...all(seven), kim: null},
        maxSignups: 7,
      ),
    );
    expect(find.text(da.matchTeamFull), findsOneWidget);
    expect(find.text(da.matchTeamPlaces(7, 7)), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MatchAnswerLine),
        matching: find.text(da.matchAnswerWaitlist),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<MatchTeamRow>(_key('match-team-waitlist')).players,
      hasLength(1),
    );
  });

  testWidgets('a loan player can be texted or removed from the team',
      (tester) async {
    await _open(
      tester,
      MatchSetup(
        MatchSetup.firstCome,
        going: all(seven),
        loanPlayers: [
          {
            'id': 5,
            'event_id': 104,
            'name': 'Lars Laan',
            'phone': '12345678',
            'created_at': '2025-01-01T12:00:00Z',
            'updated_at': '2025-01-01T12:00:00Z',
          },
        ],
      ),
    );
    await _tap(tester, find.text('Lars'));
    expect(_key('sms-external-player-5'), findsOneWidget);
    expect(_key('delete-external-player-5'), findsOneWidget);
  });

  testWidgets('a training has no line-up, tasks or loan players',
      (tester) async {
    await _open(
      tester,
      MatchSetup(
        MatchSetup.firstCome,
        going: all(seven),
        isTraining: true,
        isLeader: true,
        category: 'Afslutninger',
      ),
    );
    expect(find.text('Afslutninger'), findsOneWidget);
    expect(_key('match-lineup-section'), findsNothing);
    expect(_key('match-tasks-section'), findsNothing);
    expect(_key('match-add-external-player'), findsNothing);
    expect(_key('match-nudge'), findsOneWidget);

    await tester.tap(_key('match-actions-menu'));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(_key('edit-training-action'), findsOneWidget);
    expect(_key('match-register-result-action'), findsNothing);
    await tester.tap(_key('edit-training-action'));
    await settle(tester);
    expect(find.text(da.eventEditTraining), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('from kick-off the page asks for the result', (tester) async {
    await _open(
      tester,
      MatchSetup(
        MatchSetup.firstCome,
        going: all(seven),
        isLeader: true,
        startsIn: const Duration(hours: -1),
      ),
    );
    expect(find.text(da.matchRegisterResult), findsOneWidget);
    expect(find.text(da.matchEventTimelineTitle), findsOneWidget);
    expect(_key('match-nudge'), findsNothing);
  });

  for (final mode in [
    MatchSetup.firstCome,
    MatchSetup.leaderPicks,
    MatchSetup.coachPicks,
  ]) {
    for (final isTraining in [false, true]) {
      testWidgets('large text fits: $mode, training=$isTraining',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final setup = MatchSetup(
          mode,
          going: {mads: true, ...all(seven), bo: false},
          slots: sevenSlots,
          isLeader: true,
          isTraining: isTraining,
          notes: 'Husk begge spillersæt',
          category: isTraining ? 'Afslutninger og standardsituationer' : null,
        );
        seedDefaultFixtures(backend, TestRole.teamLeader);
        setup.install(backend);
        await pumpKopaApp(
          tester,
          user: TestRole.teamLeader.user,
          device: DeviceProfile.iPhoneSE,
          location: AppRouter.matchDetailsPath(104),
        );
        expect(tester.takeException(), isNull);
        if (_key('match-pick-team').evaluate().isNotEmpty) {
          await _tap(tester, _key('match-pick-team'));
          expect(tester.takeException(), isNull);
        } else if (!isTraining) {
          await tester.tap(_key('match-actions-menu'));
          await settle(tester, duration: const Duration(seconds: 1));
          expect(tester.takeException(), isNull);
          await tester.tap(_key('match-edit-lineup-action'));
          await settle(tester);
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
