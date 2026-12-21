// What the squad tab and member profiles offer each role. See
// test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';
import 'support/test_roles.dart';

Finder _member(int id) => find.byKey(ValueKey('team-member-$id'));

void main() {
  setUpScreenContracts();

  testScreenContract(ScreenContract(
    name: 'squad',
    location: AppRouter.profile,
    controls: [
      UiControl(
        'invite players',
        () => find.byKey(const ValueKey('invite-players')),
        roles: allRoles,
      ),
      UiControl('a squad member', () => _member(5), roles: allRoles),
    ],
  ));

  // Another player's profile: only leaders can change their role, make
  // them fine admin or remove them.
  testScreenContract(ScreenContract(
    name: 'squad_member_profile',
    location: AppRouter.profile,
    open: (tester, _) => tapAndSettle(tester, _member(5)),
    controls: [
      UiControl(
        'change team role',
        () => find.byTooltip(da.teamRoleEdit),
        roles: leaders,
      ),
    ],
  ));

  // Your own profile: a leader can step down; nobody else can change roles.
  testScreenContract(ScreenContract(
    name: 'squad_own_profile',
    location: AppRouter.profile,
    open: (tester, _) => tapAndSettle(tester, _member(TestRole.userId)),
    controls: [
      UiControl(
        'change team role',
        () => find.byTooltip(da.teamRoleEdit),
        roles: leaders,
      ),
    ],
  ));
}
