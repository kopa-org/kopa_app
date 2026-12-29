import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/team_logo_design_editor.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/player_profile.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/profile/player_profile_page.dart';
import 'package:kopa/theme/app_theme.dart';

import 'ui_contract/support/app_harness.dart';
import 'ui_contract/support/device_profiles.dart';
import 'ui_contract/support/fixtures.dart';
import 'ui_contract/support/test_roles.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

Map<String, dynamic> _playedMatch(
  String away,
  DateTime date, {
  int? home,
  int? awayGoals,
  bool participated = true,
}) =>
    {
      'event_id': 1,
      'home_team': 'Kopa FC',
      'away_team': away,
      'opponent_name': away,
      'home_team_score': home,
      'away_team_score': awayGoals,
      'is_home_team': true,
      'date': date.toIso8601String(),
      'participated': participated,
      'scored': false,
      'assisted': false,
      'player_of_the_match': false,
      'goals_count': 0,
      'assists_count': 0,
      'yellow_cards_count': 0,
      'red_cards_count': 0,
    };

void main() {
  setUpScreenContracts();

  Future<void> openSquad(
    WidgetTester tester, {
    TestRole role = TestRole.player,
    DeviceProfile device = DeviceProfile.pixel7,
  }) =>
      pumpKopaApp(
        tester,
        user: role.user,
        device: device,
        location: AppRouter.profile,
      );

  testWidgets('shirts are grouped by line, with roles under the name',
      (tester) async {
    seedDefaultFixtures(backend, TestRole.player);
    await openSquad(tester);
    expect(find.text('Målmand  1'), findsOneWidget);
    expect(find.text('Forsvar  2'), findsOneWidget);
    Finder inCard(int id, String text) =>
        find.descendant(of: _key('team-member-$id'), matching: find.text(text));
    expect(inCard(2, 'Sofie'), findsOneWidget);
    expect(inCard(2, 'Holdleder'), findsOneWidget);
    expect(find.text('Bødeansvarlig'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('large text gives two wider columns without overflow',
      (tester) async {
    seedDefaultFixtures(backend, TestRole.player);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openSquad(tester);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(_key('team-member-2')).width, greaterThan(150));
    await tester.tap(_key('team-member-2'));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tapped shirt flies to the player page and its numbers',
      (tester) async {
    seedDefaultFixtures(backend, TestRole.player);
    await openSquad(tester);
    await tester.tap(_key('team-member-2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final flying = tester
        .widgetList<Hero>(find.byType(Hero, skipOffstage: false))
        .where((hero) => hero.tag == playerShirtHeroTag(2));
    expect(flying, isNotEmpty);
    await settle(tester);

    expect(find.byType(PlayerProfilePage), findsOneWidget);
    expect(
      tester
          .widget<PlayerShirt>(find.descendant(
            of: find.byType(PlayerProfilePage),
            matching: find.byType(PlayerShirt),
          ))
          .width,
      260,
    );
    expect(find.text('Sofie Holdleder'), findsOneWidget);
    expect(find.text('Stopper, holdleder'), findsOneWidget);
    for (final number in ['8', '4', '3']) {
      expect(find.text(number), findsWidgets);
    }
    expect(find.text('Seneste kamp'), findsOneWidget);
    // Players may look, but not edit.
    expect(find.text('Rediger'), findsNothing);
  });

  testWidgets('a failed page can be tried again', (tester) async {
    seedDefaultFixtures(backend, TestRole.player);
    var fails = true;
    final user = TestRole.player.user;
    backend.get('/user/:id/profile', (_) {
      if (fails) return http.Response('{}', 500);
      return {
        'profile': {
          'player': {
            'id': 2,
            'name': 'Sofie Holdleder',
            'email': 'x',
            'role_id': 2,
            'is_team_owner': true,
            'created_at': user.createdAt.toIso8601String(),
            'updated_at': user.updatedAt.toIso8601String(),
          },
          'player_plus_summary': {'matches_played': 19},
        },
      };
    });
    await openSquad(tester);
    await tester.tap(_key('team-member-2'));
    await settle(tester);
    expect(find.text('Sofie Holdleder'), findsOneWidget);
    fails = false;
    await tester.tap(find.text('Prøv igen'));
    await settle(tester);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('Seneste kamp'), findsNothing);
  });

  test('the latest match is the newest one played with a result', () {
    PlayerMatchHistoryItem? latest(List<Map<String, dynamic>> matches) =>
        latestPlayedMatch(
            matches.map(PlayerMatchHistoryItem.fromJson).toList());

    expect(latest([]), isNull);
    expect(
      latest([
        _playedMatch('Gammel', DateTime(2026, 4, 1), home: 1, awayGoals: 0),
        _playedMatch('Nyest', DateTime(2026, 5, 1), home: 2, awayGoals: 2),
        _playedMatch('Uden resultat', DateTime(2026, 6, 1)),
        _playedMatch('Ikke med', DateTime(2026, 6, 2),
            home: 1, awayGoals: 1, participated: false),
      ])?.awayTeam,
      'Nyest',
    );
  });

  test('a coming day has its date from a week away', () {
    final now = DateTime(2026, 12, 29, 20);
    expect(DateHelper.getUpcomingDay(DateTime(2027, 1, 2, 9), now: now),
        isNot(contains('2')));
    expect(DateHelper.getUpcomingDay(DateTime(2027, 1, 5, 9), now: now),
        contains('5'));
  });

  testWidgets('a colour from an earlier palette stays on offer',
      (tester) async {
    var design = const TeamLogoDesign(color: Color(0xFFD22B2B));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (_, setState) => TeamLogoDesignEditor(
            design: design,
            onChanged: (next) => setState(() => design = next),
          ),
        ),
      ),
    ));
    expect(_key('team-logo-color-#D22B2B'), findsOneWidget);
    expect(find.bySemanticsLabel('Nuværende farve'), findsOneWidget);
    await tester.tap(_key('team-logo-shape-shield'));
    await tester.pump();
    expect(design.color, const Color(0xFFD22B2B));
    expect(design.shape, TeamLogoShape.shield);
    await tester.tap(_key('team-logo-color-#1257B5'));
    await tester.pump();
    expect(design.color, const Color(0xFF1257B5));
    expect(design.shape, TeamLogoShape.shield);
  });

  testWidgets('a leader answers a request with full-size buttons',
      (tester) async {
    seedDefaultFixtures(backend, TestRole.teamLeader);
    var waiting = true;
    backend
      ..get(
          '/teams/:id/join_requests',
          (_) => {
                'join_requests': [
                  if (waiting)
                    {
                      'id': 7,
                      'user_name': 'Ny Spiller',
                      'inserted_at': '2026-12-01T12:00:00Z',
                    },
                ],
              })
      ..post('/team_join_requests/:id/approve', (_) {
        waiting = false;
        return {'success': true};
      });
    await pumpKopaApp(
      tester,
      user: TestRole.teamLeader.user,
      device: DeviceProfile.iPhoneSE,
      location: AppRouter.teamJoinRequests,
    );
    final approve = find.byTooltip('Godkend Ny Spiller');
    expect(tester.getSize(approve).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(approve);
    await settle(tester);
    expect(find.text('Ny Spiller'), findsNothing);
    expect(backend.requests, contains('POST /team_join_requests/7/approve'));
  });
}
