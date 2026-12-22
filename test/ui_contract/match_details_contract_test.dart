// What a match's details page offers each role. See
// test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';

void main() {
  setUpScreenContracts();

  // An upcoming match the user has accepted (fixture id 104).
  testScreenContract(ScreenContract(
    name: 'match_details',
    location: AppRouter.matchDetailsPath(104),
    controls: [
      // Found by its screen reader label, so losing the label fails too.
      UiControl(
        'back',
        () => find.bySemanticsLabel(da.uiBack),
        roles: allRoles,
      ),
      // Enter result and delete: every member, by decision (README "Role
      // decisions").
      UiControl(
        'match actions menu',
        () => find.byKey(const ValueKey('match-actions-menu')),
        roles: allRoles,
      ),
      UiControl(
        'manage recurring tasks',
        () => find.text(da.matchTasksManage),
        roles: leaders,
        scrollIntoView: true,
      ),
    ],
  ));

  // Who is coming. Everybody may add a loan player.
  testScreenContract(ScreenContract(
    name: 'match_details_attendance',
    location: AppRouter.matchDetailsPath(104),
    open: (tester, role) => tapAndSettle(
      tester,
      find.byKey(const ValueKey('match-details-segment-attendance')),
    ),
    controls: [
      UiControl(
        'add loan player',
        () => find.byKey(const ValueKey('match-add-external-player')),
        roles: allRoles,
      ),
    ],
  ));
}
