// What a match's details page offers each role. See
// test/ui_contract/README.md.
import 'package:flutter/cupertino.dart';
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
      // Found by icon: the button has no accessibility label (see README).
      UiControl(
        'back',
        () => find.byIcon(CupertinoIcons.back),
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
}
