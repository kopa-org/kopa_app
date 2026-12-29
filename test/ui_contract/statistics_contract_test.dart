// The statistics tab is the same for every role; this pins its layout and
// what each of its four tabs offers. See test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/statistics/statistics_page.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';
import 'support/statistics_fixtures.dart';

void main() {
  setUpScreenContracts();

  Finder key(String value) => find.byKey(ValueKey(value));

  ScreenContract tab(
    String name,
    StatisticsTab tab, {
    List<UiControl> controls = const [],
    Future<void> Function(WidgetTester tester)? open,
  }) =>
      ScreenContract(
        name: name,
        location: AppRouter.statistics,
        fixtures: (backend, _) {
          seedInFormFixtures(backend);
          StatisticsPage.tab.value = tab;
        },
        open: open == null ? null : (tester, _) => open(tester),
        controls: [
          if (open == null)
            for (final tab in StatisticsTab.values)
              UiControl(
                'the ${tab.name} tab',
                () => key('statistics-tab-${tab.index}'),
                roles: allRoles,
              ),
          ...controls,
        ],
      );

  testScreenContract(tab(
    'statistics',
    StatisticsTab.personal,
    controls: [
      UiControl('compare', () => key('statistics-compare'), roles: allRoles),
      UiControl(
        'my goals',
        () => key('statistics-tile-goals'),
        roles: allRoles,
      ),
    ],
  ));

  testScreenContract(tab(
    'statistics_team',
    StatisticsTab.team,
    controls: [
      UiControl(
        'matches without me',
        () => find.text(da.statisticsFilterWithoutYou),
        roles: allRoles,
      ),
    ],
  ));

  testScreenContract(tab('statistics_players', StatisticsTab.players));

  testScreenContract(tab(
    'statistics_in_form',
    StatisticsTab.inForm,
    controls: [
      UiControl('my latest match', () => key('in-form-latest'),
          roles: allRoles),
      UiControl(
        'how points work',
        () => find.text(da.inFormSeeHowPointsWork),
        roles: allRoles,
        scrollIntoView: true,
      ),
      UiControl(
        'filters',
        () => key('in-form-filter'),
        roles: allRoles,
        scrollIntoView: true,
      ),
    ],
  ));

  testScreenContract(tab(
    'statistics_points_system',
    StatisticsTab.inForm,
    open: (tester) =>
        tapAndSettle(tester, find.text(da.inFormSeeHowPointsWork)),
    controls: [
      UiControl('back', () => find.byTooltip(da.uiBack), roles: allRoles),
    ],
  ));
}
