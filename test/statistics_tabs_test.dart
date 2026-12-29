import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/component/error_message.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/in_form/in_form_page.dart';
import 'package:kopa/page/in_form/in_form_player_page.dart';
import 'package:kopa/page/in_form/in_form_points_system_page.dart';
import 'package:kopa/page/statistics/statistics_page.dart';

import 'ui_contract/support/app_harness.dart';
import 'ui_contract/support/device_profiles.dart';
import 'ui_contract/support/fixtures.dart';
import 'ui_contract/support/screen_contract.dart' show da;
import 'ui_contract/support/statistics_fixtures.dart';
import 'ui_contract/support/test_roles.dart';

void main() {
  setUpScreenContracts();
  setUp(() => StatisticsPage.tab.value = StatisticsTab.personal);

  Future<KopaTestApp> open(
    WidgetTester tester, {
    StatisticsTab tab = StatisticsTab.personal,
    List<Map<String, dynamic>>? matches,
    String location = AppRouter.statistics,
    DeviceProfile device = DeviceProfile.iPhone15,
  }) async {
    seedDefaultFixtures(backend, TestRole.player);
    seedInFormFixtures(backend);
    if (matches != null) {
      backend.get('/statistics/:teamId/matches', (_) => {'matches': matches});
    }
    StatisticsPage.tab.value = tab;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
    return pumpKopaApp(
      tester,
      user: TestRole.player.user,
      device: device,
      location: location,
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester, duration: const Duration(seconds: 1));
  }

  Finder tabButton(StatisticsTab tab) =>
      find.byKey(ValueKey('statistics-tab-${tab.index}'));

  testWidgets('the open tab is remembered, and links can choose one',
      (tester) async {
    final app = await open(tester);
    await tap(tester, tabButton(StatisticsTab.team));
    app.router.go(AppRouter.home);
    await settle(tester);
    app.router.go(AppRouter.statistics);
    await settle(tester);
    expect(find.byKey(const ValueKey('statistics-team-card')), findsOneWidget);

    StatisticsPage.open(
      tester.element(find.byType(StatisticsPage)),
      StatisticsTab.inForm,
    );
    await settle(tester);
    expect(find.byType(InFormSection), findsOneWidget);
  });

  testWidgets('a number opens the players ranked by it', (tester) async {
    await open(tester, matches: matchLogOf(9));
    await tap(tester, find.byKey(const ValueKey('statistics-tile-votes')));
    expect(StatisticsPage.tab.value, StatisticsTab.players);
    // 15 votes, 14, and two players with 12.
    expect(find.text('15'), findsOneWidget);
    expect(find.text('Delt nr. 3'), findsOneWidget);
    // Nobody voted for Lise, who is on the list below the shirts.
    expect(find.byKey(const ValueKey('statistics-player-5')), findsOneWidget);
  });

  testWidgets('a shared place says so', (tester) async {
    await open(tester, tab: StatisticsTab.players, matches: [
      for (final match in matchLogOf(1))
        {
          ...match,
          'players': [
            for (final player in match['players'] as List)
              {...player as Map<String, dynamic>, 'goals': 1},
          ],
        },
    ]);
    expect(find.text('Delt nr. 1'), findsNWidgets(3));
  });

  testWidgets('compare with any teammate', (tester) async {
    await open(tester, matches: matchLogOf(9));
    await tap(tester, find.byKey(const ValueKey('statistics-compare')));
    await tap(tester, find.byKey(const ValueKey('statistics-mate-5')));
    // Lise has not played, and is still there to compare with.
    expect(find.text('Lise'), findsNWidgets(2));
    await tap(tester, find.byKey(const ValueKey('statistics-compare')));
    expect(find.byKey(const ValueKey('statistics-mate-5')), findsNothing);
  });

  testWidgets('the team with and without you', (tester) async {
    await open(tester, tab: StatisticsTab.team, matches: matchLogOf(9));
    expect(find.text('i 9 kampe'), findsOneWidget);
    await tap(tester, find.text('Med dig'));
    expect(find.text('i 7 kampe'), findsOneWidget);
    await tap(tester, find.text('Uden dig'));
    expect(find.text('i 2 kampe'), findsOneWidget);
  });

  testWidgets('the chart shows ten matches at a time, with all in the totals',
      (tester) async {
    await open(tester, tab: StatisticsTab.team, matches: matchLogOf(30));
    expect(find.text('i 30 kampe'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kamp 21–30 af 30'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Modstander 30'), findsOneWidget);

    await tap(tester, find.byKey(const ValueKey('match-column-24')));
    expect(find.text('Modstander 25'), findsOneWidget);

    await tester.drag(
      find.byKey(const ValueKey('match-column-24')),
      const Offset(330, 0),
    );
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text('Kamp 21–30 af 30'), findsNothing);

    // The arrows do the same, all the way to the first match.
    for (var i = 0; i < 3; i++) {
      final older = find.byTooltip(da.statisticsChartOlder);
      if (older.evaluate().isEmpty) break;
      await tester.tap(older, warnIfMissed: false);
      await settle(tester, duration: const Duration(seconds: 1));
    }
    expect(find.text('Kamp 1–10 af 30'), findsOneWidget);
  });

  testWidgets('thirteen goals fit in the chart', (tester) async {
    await open(
      tester,
      tab: StatisticsTab.team,
      matches: matchLogOf(9,
          change: (i, match) => i == 8 ? {...match, 'own_score': 13} : match),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text('+8'), findsOneWidget);
    expect(find.text('13–1'), findsOneWidget);
  });

  testWidgets('a season without matches says so', (tester) async {
    await open(tester, matches: const []);
    for (final tab in [
      StatisticsTab.personal,
      StatisticsTab.team,
      StatisticsTab.players,
    ]) {
      await tap(tester, tabButton(tab));
      expect(find.text('Ingen spillede kampe endnu.'), findsOneWidget);
    }
  });

  testWidgets('a player without matches sees zeros, not an error',
      (tester) async {
    await open(tester, matches: [
      for (final match in matchLogOf(3))
        {
          ...match,
          'players': [
            for (final player in match['players'] as List)
              if ((player as Map)['user_id'] != 1) player,
          ],
        },
    ]);
    expect(find.text('Ud af 3'), findsOneWidget);
    await tap(tester, tabButton(StatisticsTab.team));
    await tap(tester, find.text('Med dig'));
    expect(
      find.text('Du har ikke været med i en kamp endnu.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an error can be tried again', (tester) async {
    seedDefaultFixtures(backend, TestRole.player);
    var fail = true;
    backend.get(
      '/statistics/:teamId/matches',
      (_) => fail ? http.Response('{}', 500) : {'matches': matchLogOf(2)},
    );
    await pumpKopaApp(
      tester,
      user: TestRole.player.user,
      device: DeviceProfile.iPhone15,
      location: AppRouter.statistics,
    );
    expect(find.byType(ErrorMessage), findsOneWidget);
    fail = false;
    await tester.tap(find.text('Prøv igen'));
    await settle(tester);
    expect(find.byType(ErrorMessage), findsNothing);
    expect(find.text('Ud af 2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('I form: place, latest match, rules and a player',
      (tester) async {
    await open(tester, tab: StatisticsTab.inForm);
    expect(find.text('4,5 op til nr. 3'), findsOneWidget);
    expect(find.text('Afgørende scoring'), findsNothing);
    await tap(tester, find.byKey(const ValueKey('in-form-latest')));
    expect(find.text('Afgørende scoring'), findsOneWidget);

    await tap(tester, find.text('Sådan får du point'));
    expect(find.byType(InFormPointsSystemPage), findsOneWidget);
    await tester.tap(find.byTooltip(da.uiBack));
    await settle(tester);

    await tap(tester, find.text('Sofie'));
    expect(find.byType(InFormPlayerPage), findsOneWidget);
    expect(find.text('Nr. 3 på holdet'), findsOneWidget);
  });

  testWidgets('I form: a position filter can be taken off again',
      (tester) async {
    await open(tester, tab: StatisticsTab.inForm);
    await tap(tester, find.byKey(const ValueKey('in-form-filter')));
    await tester.tap(find.text('Angriber').last);
    await settle(tester);
    expect(find.text('Ahmed'), findsOneWidget);
    expect(find.text('Sofie'), findsNothing);
    await tap(tester, find.widgetWithText(InputChip, 'Angriber'));
    await settle(tester);
    expect(find.text('Sofie'), findsOneWidget);
  });

  testWidgets('a season picked on I form changes every tab', (tester) async {
    await open(tester, tab: StatisticsTab.inForm);
    await tap(tester, find.byKey(const ValueKey('in-form-filter')));
    await tester.tap(find.text('Forår 2026').last);
    await settle(tester);
    expect(
      backend.requests.map((request) => '$request'),
      contains(allOf(contains('in_form/leaderboard'), contains('season_id='))),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await settle(tester, duration: const Duration(seconds: 1));
    await tap(tester, tabButton(StatisticsTab.team));
    await settle(tester);
    expect(find.textContaining('Forår 2026'), findsWidgets);
  });

  testWidgets('the old in-form link still opens the table', (tester) async {
    await open(tester, location: AppRouter.playerPlusInForm);
    expect(find.byType(InFormPage), findsOneWidget);
    expect(find.byType(InFormLeagueTable), findsOneWidget);
  });

  for (final device in [DeviceProfile.iPhoneSE, DeviceProfile.pixel7]) {
    testWidgets('nothing overflows with large text on ${device.name}',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(tester, matches: matchLogOf(30), device: device);
      for (final tab in StatisticsTab.values) {
        await tap(tester, tabButton(tab));
        await settle(tester);
        for (var i = 0; i < 6; i++) {
          await tester.dragFrom(
            Offset(device.size.width / 2, device.size.height * .6),
            const Offset(0, -350),
          );
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(tester.takeException(), isNull, reason: tab.name);
        StatisticsPage.tab.value = StatisticsTab.personal;
        await tester.pump();
        await tester.drag(find.byType(ListView).first, const Offset(0, 5000));
        await settle(tester, duration: const Duration(seconds: 1));
      }
      await tap(tester, find.byKey(const ValueKey('statistics-compare')));
      expect(tester.takeException(), isNull, reason: 'compare');
    }, variant: DeviceVariant([device]));
  }
}
