// The flow after a match: what each step lets you do, and exactly what is
// sent to the server.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/match_poll_user_votes_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_page.dart';
import 'package:kopa/page/match/after_match/after_match_repository.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/page/match/match_score_sheet_preview.dart';
import 'package:kopa/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  late _Server server;
  setUp(() => server = _Server());

  AfterMatchCubit open({UserDetails? user}) {
    final cubit = server.cubit(user: user);
    addTearDown(cubit.close);
    return cubit;
  }

  /// Saves 3–2 and lands on the scorers.
  Future<AfterMatchCubit> atGoals() async {
    final cubit = open();
    for (var i = 0; i < 3; i++) {
      cubit.changeScore(home: true, by: 1);
    }
    cubit
      ..changeScore(home: false, by: 1)
      ..changeScore(home: false, by: 1);
    await cubit.saveScore();
    expect(cubit.state.step, AfterMatchStep.goals);
    return cubit;
  }

  void goal(AfterMatchCubit cubit, int scorer, [int? assist]) {
    cubit.tapScorer(_player(cubit, scorer));
    assist == null ? cubit.noAssist() : cubit.tapScorer(_player(cubit, assist));
  }

  Future<AfterMatchCubit> atVote() async {
    final cubit = await atGoals();
    await cubit.saveGoals();
    expect(cubit.state.step, AfterMatchStep.vote);
    return cubit;
  }

  group('score', () {
    test('starts at 0–0, stays between 0 and 20, and saves home and away', () {
      final cubit = open()..changeScore(home: true, by: -1);
      expect((cubit.state.home, cubit.state.away), (0, 0));
      for (var i = 0; i < 25; i++) {
        cubit.changeScore(home: false, by: 1);
      }
      expect((cubit.state.home, cubit.state.away), (0, 20));
    });

    test('a double tap saves once', () async {
      final cubit = open()..changeScore(home: true, by: 1);
      await Future.wait([cubit.saveScore(), cubit.saveScore()]);
      expect(server.scores, [(1, 0)]);
      expect(cubit.result, (1, 0));
    });

    test('a failure stays on the step and can be tried again', () async {
      server.failNext('score');
      final cubit = open()..changeScore(home: true, by: 1);
      await cubit.saveScore();
      expect(cubit.state.step, AfterMatchStep.score);
      expect(cubit.state.error, AfterMatchError.score);
      expect(cubit.result, isNull);
      await cubit.saveScore();
      expect(server.scores, [(1, 0)]);
      expect(cubit.state.step, AfterMatchStep.goals);
    });

    test('when only the players are missing the score is not sent again',
        () async {
      server.failNext('match');
      final cubit = open()..changeScore(home: true, by: 1);
      await cubit.saveScore();
      expect(cubit.state.error, AfterMatchError.players);
      await cubit.saveScore();
      expect(server.scores, hasLength(1));
      expect(cubit.state.step, AfterMatchStep.goals);
    });

    test('an unchanged result is not sent, a corrected one is', () async {
      server
        ..homeScore = 2
        ..awayScore = 1;
      final cubit = open();
      await cubit.saveScore();
      expect(server.scores, isEmpty);
      cubit
        ..back()
        ..changeScore(home: false, by: 1);
      await cubit.saveScore();
      expect(server.scores, [(2, 2)]);
    });

    test('0 goals for us skips the scorers, also on the way back', () async {
      final cubit = open()..changeScore(home: false, by: 1);
      await cubit.saveScore();
      expect(cubit.state.step, AfterMatchStep.vote);
      cubit.back();
      expect(cubit.state.step, AfterMatchStep.score);
    });

    test('away from home our goals are the second number', () async {
      server.ownIsHome = false;
      final cubit = open()..changeScore(home: false, by: 1);
      await cubit.saveScore();
      expect(cubit.state.step, AfterMatchStep.goals);
      expect(cubit.state.own, 1);
    });

    test('nobody signed up: straight to the end', () async {
      server
        ..players = []
        ..loanPlayers = [];
      final cubit = open()..changeScore(home: true, by: 1);
      await cubit.saveScore();
      expect(cubit.state.step, AfterMatchStep.finish);
    });
  });

  group('goals', () {
    test('only those who played can score, loan players too', () async {
      server.players = [
        _attendance(1),
        _attendance(2, selected: null),
        _attendance(3, selected: false),
        _attendance(4, attending: false),
      ];
      final cubit = await atGoals();
      expect(cubit.state.scorers.map((p) => p.stableId),
          unorderedEquals([1, 2, -7]));
    });

    test('sends every goal with its assist, once, without a minute', () async {
      final cubit = await atGoals();
      goal(cubit, 4, 2);
      goal(cubit, -7);
      goal(cubit, 4, -7);
      // No more goals than we scored.
      cubit.tapScorer(_player(cubit, 1));
      expect(cubit.state.goals, hasLength(3));

      await Future.wait([cubit.saveGoals(), cubit.saveGoals()]);
      expect(server.eventRequests, hasLength(1));
      expect(server.eventRequests.single.map((c) => c.toJson()), [
        {
          'event_id': 42,
          'type': 'GOAL',
          'team_id': 10,
          'goalscorer_user_id': 4,
          'assist_maker_user_id': 2,
        },
        {
          'event_id': 42,
          'type': 'GOAL',
          'team_id': 10,
          'goalscorer_external_player_id': 7,
        },
        {
          'event_id': 42,
          'type': 'GOAL',
          'team_id': 10,
          'goalscorer_user_id': 4,
          'assist_maker_external_player_id': 7,
        },
      ]);
      expect(cubit.state.step, AfterMatchStep.vote);

      // Back and forward again changes nothing.
      cubit.back();
      await cubit.saveGoals();
      expect(server.eventRequests, hasLength(1));
      expect(server.deleted, isEmpty);
    });

    test('goals without a name are allowed', () async {
      final cubit = await atGoals();
      expect(cubit.state.goalsWithoutName, 3);
      goal(cubit, 1);
      expect(cubit.state.goalsWithoutName, 2);
      await cubit.saveGoals();
      expect(server.eventRequests.single, hasLength(1));
      cubit.back();
      goal(cubit, 2);
      await cubit.saveGoals();
      expect(server.eventRequests.last.single.goalscorerUserId, 2);
      expect(server.goals, hasLength(2));
    });

    test('undo takes back the goal being given; back does the same', () async {
      final cubit = await atGoals();
      cubit
        ..tapScorer(_player(cubit, 1))
        ..undoGoal();
      expect(cubit.state.goals, isEmpty);
      cubit
        ..tapScorer(_player(cubit, 1))
        ..back();
      expect(cubit.state.goals, isEmpty);
      expect(cubit.state.step, AfterMatchStep.goals);
    });

    test('the scorer cannot assist; an older goal can be changed', () async {
      final cubit = await atGoals();
      goal(cubit, 1);
      goal(cubit, 2);
      cubit
        ..editGoal(0)
        ..tapScorer(_player(cubit, 1));
      expect(cubit.state.asking, 0);
      cubit.undoGoal();
      expect(cubit.state.goals, hasLength(2));
      cubit
        ..editGoal(0)
        ..tapScorer(_player(cubit, 4));
      expect(cubit.state.goals.first.assist!.userId, 4);
      cubit
        ..editGoal(0)
        ..removeEditedGoal();
      expect(cubit.state.goals.single.scorer.userId, 2);
    });

    test('"skip for the rest" stops asking until asked to again', () async {
      final cubit = await atGoals();
      cubit
        ..tapScorer(_player(cubit, 1))
        ..stopAskingForAssists()
        ..tapScorer(_player(cubit, 2));
      expect(cubit.state.asking, isNull);
      expect(cubit.state.goals, hasLength(2));
      cubit
        ..askForAssistsAgain()
        ..tapScorer(_player(cubit, 4));
      expect(cubit.state.asking, 2);
    });

    test('a lower score drops the last goals that are not saved', () async {
      final cubit = await atGoals();
      goal(cubit, 1);
      goal(cubit, 2);
      goal(cubit, 4);
      cubit
        ..back()
        ..changeScore(home: true, by: -1);
      expect(cubit.state.goals.map((g) => g.scorer.userId), [1, 2]);
    });

    test('a failure keeps the goals and the retry sends them once', () async {
      final cubit = await atGoals();
      goal(cubit, 1);
      server.failNext('events');
      await cubit.saveGoals();
      expect(cubit.state.error, AfterMatchError.goals);
      expect(cubit.state.goals, hasLength(1));
      await cubit.saveGoals();
      expect(server.goals, hasLength(1));
      expect(cubit.state.step, AfterMatchStep.vote);
    });

    test('a lost answer does not save the goals twice', () async {
      final cubit = await atGoals();
      goal(cubit, 1, 2);
      goal(cubit, 1, 2);
      server.loseNextAnswer('events');
      await cubit.saveGoals();
      expect(cubit.state.error, AfterMatchError.goals);
      await cubit.saveGoals();
      expect(server.eventRequests, hasLength(1));
      expect(server.goals, hasLength(2));
      expect(cubit.state.step, AfterMatchStep.vote);
    });

    test('goals that were already there are shown and not sent', () async {
      server.events = [_goalEvent(1, 4, assist: 2, minute: 12)];
      final cubit = await atGoals();
      expect(cubit.state.goals.single.assist!.userId, 2);
      goal(cubit, 1);
      await cubit.saveGoals();
      expect(server.eventRequests.single, hasLength(1));
      expect(server.eventRequests.single.single.goalscorerUserId, 1);
      expect(server.deleted, isEmpty);
    });

    test('a changed assist replaces the goal, in place and with its minute',
        () async {
      server.events = [
        _goalEvent(1, 4, minute: 12),
        _goalEvent(2, 0, type: MatchEventType.opponentGoal),
        _goalEvent(3, 1),
      ];
      final cubit = await atGoals();
      cubit
        ..editGoal(0)
        ..tapScorer(_player(cubit, 2));
      await cubit.saveGoals();
      final sent = server.eventRequests.single.single;
      expect((sent.goalscorerUserId, sent.assistMakerUserId, sent.minute),
          (4, 2, 12));
      expect(server.deleted, [1]);
      expect(
          server.log.indexOf('events'), lessThan(server.log.indexOf('delete')));
      expect(server.orders, [
        [100, 2, 3]
      ]);
    });

    test('a removed goal is deleted when going on, not before', () async {
      server.events = [_goalEvent(1, 4), _goalEvent(2, 1)];
      final cubit = await atGoals();
      cubit.undoGoal();
      expect(server.deleted, isEmpty);
      expect(cubit.state.hasUnsavedWork, isTrue);
      await cubit.saveGoals();
      expect(server.deleted, [2]);
      expect(server.eventRequests, isEmpty);
      expect(cubit.state.hasUnsavedWork, isFalse);
    });

    test('saved goals beyond a lower score wait for the user', () async {
      server.events = [_goalEvent(1, 4), _goalEvent(2, 1)];
      final cubit = open()..changeScore(home: true, by: 1);
      await cubit.saveScore();
      expect(cubit.state.hasTooManyGoals, isTrue);
      await cubit.saveGoals();
      expect(cubit.state.step, AfterMatchStep.goals);
      cubit
        ..editGoal(0)
        ..removeEditedGoal();
      await cubit.saveGoals();
      expect(server.deleted, [1]);
      expect(cubit.state.step, AfterMatchStep.vote);
    });

    test('goals from another phone are taken over, seen, and not doubled',
        () async {
      final cubit = await atGoals();
      goal(cubit, 1);
      goal(cubit, 2);
      server.events = [_goalEvent(50, 1), _goalEvent(51, 4)];
      await cubit.saveGoals();
      expect(cubit.state.error, AfterMatchError.goalsFromOthers);
      expect(cubit.state.goals.map((g) => g.scorer.userId), [1, 2, 4]);
      await cubit.saveGoals();
      expect(server.eventRequests.single.single.goalscorerUserId, 2);
      expect(server.goals, hasLength(3));
      expect(cubit.state.step, AfterMatchStep.vote);
    });

    test('too many goals from another phone: the user looks first', () async {
      final cubit = await atGoals();
      goal(cubit, 1);
      goal(cubit, 1);
      goal(cubit, 1);
      server.events = [_goalEvent(50, 4)];
      await cubit.saveGoals();
      expect(cubit.state.error, AfterMatchError.goalsFromOthers);
      expect(server.eventRequests, isEmpty);
      expect(cubit.state.hasTooManyGoals, isTrue);
      await cubit.saveGoals();
      expect(server.eventRequests, isEmpty);
    });
  });

  group('player of the match', () {
    test('counts votes with undo and sends one poll, most votes first',
        () async {
      final cubit = await atVote();
      for (final id in [2, 4, 4, -7, 1]) {
        cubit.vote(_player(cubit, id));
      }
      cubit.undoVote();
      expect(cubit.state.leaders.single.userId, 4);
      await Future.wait([cubit.saveVotes(), cubit.saveVotes()]);
      expect(server.pollRequests, ['create 4:2 2:1 -7:1']);
      expect(cubit.state.step, AfterMatchStep.finish);
      expect(cubit.state.winners.single.userId, 4);

      cubit.back();
      await cubit.saveVotes();
      expect(server.pollRequests, hasLength(1));
    });

    test('changed votes after going back update the same poll', () async {
      final cubit = await atVote();
      cubit.vote(_player(cubit, 1));
      await cubit.saveVotes();
      cubit
        ..back()
        ..vote(_player(cubit, 2))
        ..vote(_player(cubit, 2));
      await cubit.saveVotes();
      expect(server.pollRequests, ['create 1:1', 'update 2:2 1:1']);
      expect(cubit.state.winners.single.userId, 2);
    });

    test('a tie has several winners', () async {
      final cubit = await atVote();
      cubit
        ..vote(_player(cubit, 1))
        ..vote(_player(cubit, 2));
      await cubit.saveVotes();
      expect(cubit.state.winners.map((p) => p.userId), [1, 2]);
    });

    test('skipping sends nothing and names nobody', () async {
      final cubit = await atVote();
      cubit
        ..vote(_player(cubit, 1))
        ..skipVote();
      expect(cubit.state.step, AfterMatchStep.finish);
      expect(cubit.state.winners, isEmpty);
      expect(cubit.state.hasUnsavedWork, isFalse);
      expect(server.pollRequests, isEmpty);
    });

    test('an existing poll is shown and never created again', () async {
      server.poll = _poll({4: 2, 1: 1});
      final cubit = await atVote();
      expect(cubit.state.voteCounts, {4: 2, 1: 1});
      await cubit.saveVotes();
      expect(server.pollRequests, isEmpty);
      expect(cubit.state.winners.single.userId, 4);
    });

    test('a lost answer does not create a second poll', () async {
      final cubit = await atVote();
      cubit.vote(_player(cubit, 1));
      server.loseNextAnswer('poll');
      await cubit.saveVotes();
      expect(cubit.state.error, AfterMatchError.vote);
      await cubit.saveVotes();
      expect(server.pollRequests, ['create 1:1']);
      expect(cubit.state.step, AfterMatchStep.finish);
    });

    test('a poll from another phone is shown, not overwritten', () async {
      final cubit = await atVote();
      cubit.vote(_player(cubit, 1));
      server.poll = _poll({4: 3});
      await cubit.saveVotes();
      expect(cubit.state.error, AfterMatchError.voteFromOthers);
      expect(server.pollRequests, isEmpty);
      expect(cubit.state.voteCounts, {4: 3});
    });
  });

  group('on screen', () {
    Future<(AfterMatchCubit, List<Object?>)> pump(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      double scale = 1,
      UserDetails? user,
      Locale locale = const Locale('da'),
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final cubit = open(user: user);
      final popped = <Object?>[];
      await tester.pumpWidget(Provider.value(
        value: const AppFeatureFlags(showFineBox: true),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: scale > 1,
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) => TextButton(
              child: const Text('open'),
              onPressed: () async => popped.add(
                await Navigator.of(context).push<Object?>(MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: cubit,
                    child: const AfterMatchPage(
                      homeTeam: 'Kopa FC',
                      awayTeam: 'Vanløse IF',
                    ),
                  ),
                )),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return (cubit, popped);
    }

    Future<void> tap(WidgetTester tester, String key) async {
      final finder = find.byKey(ValueKey('after-match-$key'));
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    for (final (size, scale, locale) in [
      (const Size(390, 844), 1.0, const Locale('da')),
      (const Size(320, 568), 2.0, const Locale('da')),
      (const Size(320, 568), 2.0, const Locale('en')),
    ]) {
      testWidgets('the whole way through at $size, text x$scale, $locale',
          (tester) async {
        final l10n = lookupAppLocalizations(locale);
        final (_, popped) =
            await pump(tester, size: size, scale: scale, locale: locale);
        await tap(tester, 'home-plus');
        await tap(tester, 'home-plus');
        await tap(tester, 'home-minus');
        await tap(tester, 'home-plus');
        await tap(tester, 'away-plus');
        await tester.tap(find.text(l10n.afterMatchSaveScore('2–1')));
        await tester.pumpAndSettle();

        await tap(tester, 'player-4');
        expect(find.text(l10n.afterMatchAssistHint('Anders')), findsOneWidget);
        await tap(tester, 'no-assist');
        expect(find.text(l10n.afterMatchContinueUnnamed(1)), findsOneWidget);
        await tap(tester, 'player--7');
        await tap(tester, 'player-1');
        await tap(tester, 'save-goals');

        expect(find.text(l10n.afterMatchPickPlayer), findsOneWidget);
        await tap(tester, 'player-4');
        await tester.tap(find.text(l10n.afterMatchCrown('Anders')));
        await tester.pumpAndSettle();

        expect(find.text(l10n.afterMatchWin('Vanløse IF')), findsOneWidget);
        expect(find.text('Anders 1'), findsOneWidget);
        expect(find.text('Bo 1'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tap(tester, 'done');
        expect(popped, [(2, 1)]);
      });
    }

    testWidgets('"give fines" is only there for those who give fines',
        (tester) async {
      await pump(tester, user: _user(1));
      await tap(tester, 'save-score');
      await tap(tester, 'skip-vote');
      expect(find.byKey(const ValueKey('after-match-done')), findsOneWidget);
      expect(find.byKey(const ValueKey('after-match-fines')), findsNothing);
      expect(find.text('Uafgjort mod Vanløse IF'), findsOneWidget);
    });

    testWidgets('a fine admin gets "give fines"; a loss is called a loss',
        (tester) async {
      await pump(tester, user: _user(1, fineAdmin: true));
      await tap(tester, 'away-plus');
      await tap(tester, 'save-score');
      await tap(tester, 'skip-vote');
      expect(find.byKey(const ValueKey('after-match-fines')), findsOneWidget);
      expect(find.text('Nederlag mod Vanløse IF'), findsOneWidget);
    });

    testWidgets('closing asks first only when something would be lost',
        (tester) async {
      final (_, popped) = await pump(tester);
      await tap(tester, 'home-plus');
      await tap(tester, 'save-score');
      await tap(tester, 'player-1');
      await tap(tester, 'no-assist');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hvordan gik det?'), findsOneWidget);
      await tap(tester, 'leading');
      expect(find.text('Luk uden at gemme?'), findsOneWidget);
      await tester.tap(find.text('Bliv her'));
      await tester.pumpAndSettle();
      expect(popped, isEmpty);
      await tap(tester, 'leading');
      await tester.tap(find.text('Luk'));
      await tester.pumpAndSettle();
      // The score itself was saved.
      expect(popped, [(1, 0)]);
      expect(server.eventRequests, isEmpty);
    });

    testWidgets('nothing can be left or changed while saving', (tester) async {
      final (cubit, popped) = await pump(tester);
      server.hold = Completer<void>();
      await tap(tester, 'home-plus');
      await tester.tap(find.byKey(const ValueKey('after-match-save-score')));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.tap(find.byKey(const ValueKey('after-match-leading')));
      cubit.changeScore(home: true, by: 1);
      await tester.pump();
      expect(popped, isEmpty);
      expect(cubit.state.home, 1);
      server.hold!.complete();
      await tester.pumpAndSettle();
      expect(server.scores, [(1, 0)]);
    });

    testWidgets('showMatchScoreSheet without a match only asks for the score',
        (tester) async {
      (int, int)? result;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('da'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            child: const Text('open'),
            onPressed: () async => result = await showMatchScoreSheet(
              context: context,
              homeTeam: null,
              awayTeam: 'Vanløse IF',
              homeScore: 2,
              awayScore: 1,
              onSave: (home, away) async => server.scores.add((home, away)),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Hjemme'), findsOneWidget);
      await tap(tester, 'away-plus');
      await tap(tester, 'save-score');
      expect(server.scores, [(2, 2)]);
      expect(result, (2, 2));
    });

    testWidgets('visual reference', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(matchScoreSheetPreview());
      await tester.pumpAndSettle();
      await expectLater(find.byType(Scaffold),
          matchesGoldenFile('goldens/after_match_score.png'));
    });
  });
}

final _now = DateTime(2026, 12, 20, 11);

const _names = {
  1: 'Mads Testesen',
  2: 'Sofie Holdleder',
  3: 'Ikke Udtaget',
  4: 'Anders Angriber',
};

UserDetails _user(int id, {bool fineAdmin = false}) => UserDetails(
      id: id,
      name: _names[id]!,
      email: 'user$id@kopa.test',
      isTeamOwner: false,
      isFineAdmin: fineAdmin,
      roleId: 2,
      createdAt: _now,
      updatedAt: _now,
      teamDetails: TeamDetails(
        id: 10,
        title: 'Kopa FC',
        createdAt: _now,
        updatedAt: _now,
      ),
    );

EventAttendanceDetails _attendance(
  int id, {
  bool attending = true,
  bool? selected = true,
}) =>
    EventAttendanceDetails(
      id: id,
      userDetails: _user(id),
      isAttending: attending,
      isSelected: selected,
      createdAt: _now,
      updatedAt: _now,
    );

MatchEventDetails _goalEvent(
  int id,
  int scorer, {
  int? assist,
  int? minute,
  MatchEventType type = MatchEventType.goal,
}) =>
    MatchEventDetails(
      id: id,
      eventId: 42,
      type: type,
      minute: minute,
      sortOrder: id,
      teamId: 10,
      goalscorerUserId: scorer == 0 ? null : scorer,
      goalscorerUserName: _names[scorer] ?? '',
      assistMakerUserId: assist,
      assistMakerUserName: _names[assist],
    );

MatchPollDetails _poll(Map<int, int> votes) => MatchPollDetails(
      id: 9,
      eventId: 42,
      playerOfTheMatchDetails: _user(votes.keys.first),
      playerOfTheMatchVotes: votes.values.first,
      createdAt: _now,
      updatedAt: _now,
      matchPollUserVotesDetails: [
        for (final MapEntry(key: id, value: count) in votes.entries)
          MatchPollUserVotesDetails(
            id: id.abs(),
            matchPollId: 9,
            userId: id > 0 ? id : null,
            userName: _names[id],
            externalPlayerId: id < 0 ? -id : null,
            numberOfVotes: count,
            createdAt: _now,
            updatedAt: _now,
          ),
      ],
    );

MatchPlayer _player(AfterMatchCubit cubit, int id) =>
    cubit.state.scorers.firstWhere((player) => player.stableId == id);

/// Remembers what it was sent, like the real server would.
class _Server implements AfterMatchRepository {
  bool ownIsHome = true;
  int? homeScore;
  int? awayScore;
  List<EventAttendanceDetails> players = [
    _attendance(1),
    _attendance(2),
    _attendance(4),
  ];
  List<ExternalPlayerDetails> loanPlayers = [
    ExternalPlayerDetails(
      id: 7,
      eventId: 42,
      name: 'Bo Lånt',
      createdAt: _now,
      updatedAt: _now,
    ),
  ];
  List<MatchEventDetails> events = [];
  MatchPollDetails? poll;

  final scores = <(int, int)>[];
  final eventRequests = <List<CreateMatchEventCommand>>[];
  final deleted = <int>[];
  final orders = <List<int>>[];
  final pollRequests = <String>[];
  final log = <String>[];
  Completer<void>? hold;
  int _nextId = 100;
  String? _fail;
  String? _lose;

  Iterable<MatchEventDetails> get goals =>
      events.where((event) => event.type == MatchEventType.goal);

  /// The next [request] fails before anything is saved.
  void failNext(String request) => _fail = request;

  /// The next [request] is saved, but its answer never comes.
  void loseNextAnswer(String request) => _lose = request;

  Future<T> _answer<T>(String request, T Function() save) async {
    await hold?.future;
    if (_fail == request) {
      _fail = null;
      throw StateError('offline');
    }
    log.add(request);
    final result = save();
    if (_lose == request) {
      _lose = null;
      throw TimeoutException(request);
    }
    return result;
  }

  MatchDetails get match => MatchDetails(
        id: 42,
        homeTeam: ownIsHome ? 'Kopa FC' : 'Vanløse IF',
        awayTeam: ownIsHome ? 'Vanløse IF' : 'Kopa FC',
        date: _now,
        location: '',
        createdAt: _now,
        updatedAt: _now,
        homeTeamScore: homeScore,
        awayTeamScore: awayScore,
        attendanceDetailsList: players,
        externalPlayerDetailsList: loanPlayers,
        matchEventDetailsList: [...events],
        matchPollDetails: poll,
      );

  AfterMatchCubit cubit({UserDetails? user}) => AfterMatchCubit(
        match: match,
        user: user ?? _user(1),
        homeScore: homeScore,
        awayScore: awayScore,
        repository: this,
        saveScore: (home, away) =>
            _answer('score', () => scores.add((home, away))),
      );

  @override
  Future<MatchDetails> getMatch(int matchId) => _answer('match', () => match);

  @override
  Future<List<int>> createEvents(List<CreateMatchEventCommand> commands) =>
      _answer('events', () {
        eventRequests.add(commands);
        return [
          for (final command in commands)
            () {
              final id = _nextId++;
              events.add(MatchEventDetails(
                id: id,
                eventId: 42,
                type: command.type,
                minute: command.minute,
                sortOrder: id,
                teamId: command.teamId,
                goalscorerUserId: command.goalscorerUserId,
                goalscorerExternalPlayerId: command.goalscorerExternalPlayerId,
                goalscorerUserName: '',
                assistMakerUserId: command.assistMakerUserId,
                assistMakerExternalPlayerId:
                    command.assistMakerExternalPlayerId,
              ));
              return id;
            }(),
        ];
      });

  @override
  Future<void> deleteEvent(int eventId) => _answer('delete', () {
        deleted.add(eventId);
        events.removeWhere((event) => event.id == eventId);
      });

  @override
  Future<void> reorderEvents(int matchId, List<int> eventIds) =>
      _answer('order', () => orders.add(eventIds));

  static String _text(List<UserVote> votes) => [
        for (final vote in votes) '${vote.stableId}:${vote.votes}',
      ].join(' ');

  @override
  Future<int> createPoll(int matchId, List<UserVote> votes) =>
      _answer('poll', () {
        pollRequests.add('create ${_text(votes)}');
        poll = _poll({for (final vote in votes) vote.stableId: vote.votes});
        return 9;
      });

  @override
  Future<void> updatePoll(int pollId, List<UserVote> votes) =>
      _answer('poll', () {
        expect(pollId, 9);
        pollRequests.add('update ${_text(votes)}');
        poll = _poll({for (final vote in votes) vote.stableId: vote.votes});
      });
}
