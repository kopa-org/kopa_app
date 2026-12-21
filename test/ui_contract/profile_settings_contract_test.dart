// What the profile and settings page offers each role. See
// test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';

Finder _row(String name) => find.byKey(ValueKey('profile-settings-$name'));

void main() {
  setUpScreenContracts();

  testScreenContract(ScreenContract(
    name: 'profile_settings',
    location: AppRouter.profileSettings,
    controls: [
      UiControl('edit profile', () => _row('edit-profile'), roles: allRoles),
      // Leaders approve join requests; the fixtures have one waiting.
      UiControl(
        'players waiting for approval',
        () => _row('pending-requests'),
        roles: leaders,
      ),
      UiControl(
        'RSVP and match day settings',
        () => _row('match-day'),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'match tasks settings',
        () => _row('team-tasks'),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'import match schedule (DBU)',
        () => _row('season'),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'team logo',
        () => _row('team-logo'),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'approve new players',
        () => _row('join-requests'),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'share usage data',
        () => _row('analytics-toggle'),
        roles: allRoles,
        scrollIntoView: true,
      ),
      UiControl(
        'log out',
        () => _row('logout'),
        roles: allRoles,
        scrollIntoView: true,
      ),
    ],
  ));
}
