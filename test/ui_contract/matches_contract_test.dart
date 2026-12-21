// What the match programme offers each role. See test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_result_reminder.dart';
import 'package:kopa/component/season/season_selector.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';

void main() {
  setUpScreenContracts();

  testScreenContract(ScreenContract(
    name: 'match_programme',
    location: AppRouter.match,
    controls: [
      // Any team member may add matches and trainings (iOS: "+" in the
      // header, Android: floating button).
      UiControl(
        'create match or training',
        () => find.byKey(const ValueKey('create-match-fab')),
        roles: allRoles,
      ),
      UiControl(
        'season picker',
        () => find.byType(SeasonSelectorButton),
        roles: allRoles,
      ),
      // The fixtures include a played match with no result yet.
      UiControl(
        'enter missing result',
        () => find.byType(MatchResultReminderButton),
        roles: leaders,
      ),
    ],
  ));
}
