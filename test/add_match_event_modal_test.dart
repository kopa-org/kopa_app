import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/match/add_match_event_modal.dart';
import 'package:kopa/theme/app_theme.dart';

const _save = ValueKey('match-event-save');
const _saveAndAdd = ValueKey('match-event-save-and-add');
const _minute = ValueKey('match-event-minute-field');
Finder _player(int id) => find.byKey(ValueKey('match-event-player-$id'));
Finder _type(MatchEventType type) =>
    find.byKey(ValueKey('match-event-type-${type.name}'));

void main() {
  testWidgets('a goal is two taps: the scorer, then save', (tester) async {
    final saved = await _open(tester);
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();
    expect(saved, isEmpty, reason: 'a goal needs a scorer');

    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    // The scorer cannot assist their own goal.
    expect(_player(2), findsNothing);
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();

    expect(saved.single.toJson(), {
      'event_id': 1,
      'type': 'GOAL',
      'team_id': 10,
      'goalscorer_user_id': 2,
    });
    expect(find.byKey(_save), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('assist and minute are saved, and adding another starts over',
      (tester) async {
    final saved = await _open(tester);
    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    await tester.tap(_player(3));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_minute), '23');
    await tester.tap(find.byKey(_saveAndAdd));
    await tester.pumpAndSettle();

    expect(saved.single.assistMakerUserId, 3);
    expect(saved.single.minute, 23);
    expect(find.byKey(_save), findsOneWidget);
    expect(find.text('23'), findsNothing);
    expect(_player(2), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('an opponent goal needs no player', (tester) async {
    final saved = await _open(tester);
    // A player picked before switching type must not be sent along.
    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    await tester.tap(_type(MatchEventType.opponentGoal));
    await tester.pumpAndSettle();
    expect(find.text('Mål til B.93'), findsOneWidget);
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();
    expect(saved.single.toJson(),
        {'event_id': 1, 'type': 'OPPONENT_GOAL', 'team_id': 10});
  });

  testWidgets('a substitution needs both players', (tester) async {
    final saved = await _open(tester);
    await tester.tap(_type(MatchEventType.substitution));
    await tester.pumpAndSettle();
    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();
    expect(saved, isEmpty);
    await tester.tap(_player(3));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();
    expect(saved.single.goalscorerUserId, 2);
    expect(saved.single.assistMakerUserId, 3);
  });

  testWidgets('a player going off does not become the assist maker',
      (tester) async {
    final saved = await _open(tester);
    await tester.tap(_type(MatchEventType.substitution));
    await tester.pumpAndSettle();
    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    await tester.tap(_player(3));
    await tester.pumpAndSettle();
    await tester.tap(_type(MatchEventType.goal));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_save));
    await tester.pumpAndSettle();
    expect(saved.single.goalscorerUserId, 2);
    expect(saved.single.assistMakerUserId, isNull);
  });

  testWidgets('players in the match are listed first', (tester) async {
    await _open(tester, matchDayPlayerIds: {3});
    expect(find.text('Med i kampen'), findsOneWidget);
    expect(tester.getTopLeft(_player(3)).dy,
        lessThan(tester.getTopLeft(_player(2)).dy));
  });

  testWidgets('a failed save keeps what was entered', (tester) async {
    await _open(tester, fail: true);
    await tester.tap(_player(2));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_save));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
        find.text('Hændelserne kunne ikke gemmes. Prøv igen.'), findsWidgets);
    expect(find.text('Alice Jensen'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}

Future<List<CreateMatchEventCommand>> _open(
  WidgetTester tester, {
  Set<int> matchDayPlayerIds = const {},
  bool fail = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final now = DateTime(2026, 1, 1);
  final user = UserDetails(
      id: 1,
      name: 'Owner',
      email: 'owner@example.com',
      isTeamOwner: true,
      roleId: 1,
      createdAt: now,
      updatedAt: now,
      teamDetails:
          TeamDetails(id: 10, title: 'Kopa', createdAt: now, updatedAt: now));
  final saved = <CreateMatchEventCommand>[];
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    locale: const Locale('da'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
        builder: (context) => Scaffold(
            body: TextButton(
                onPressed: () => showAddMatchEventModal(
                      context,
                      1,
                      const [
                        MatchPlayer(userId: 2, name: 'Alice Jensen'),
                        MatchPlayer(userId: 3, name: 'Bob Hansen'),
                      ],
                      user,
                      () async {},
                      matchDayPlayerIds: matchDayPlayerIds,
                      opponentName: 'B.93',
                      saveEvents: (commands) async {
                        if (fail) throw Exception('offline');
                        saved.addAll(commands);
                        return [1];
                      },
                    ),
                child: const Text('Open')))),
  ));
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return saved;
}
