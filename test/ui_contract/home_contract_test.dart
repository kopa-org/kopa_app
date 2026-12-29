// What the home tab offers each role. See test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';

void main() {
  setUpScreenContracts();

  testScreenContract(ScreenContract(
    name: 'home',
    location: AppRouter.home,
    controls: [
      UiControl(
        'calendar',
        () => find.byTooltip(da.uiCalendar),
        roles: allRoles,
      ),
      UiControl(
        'profile and settings',
        () => find.byKey(const ValueKey('home-profile-button')),
        roles: allRoles,
      ),
      // Only leaders approve join requests, so only they see the count.
      UiControl(
        'pending join requests badge',
        () => find.byKey(const ValueKey('home-profile-badge')),
        roles: leaders,
        tappable: false,
      ),
      UiControl(
        'RSVP: not coming',
        () => find.byKey(const ValueKey('match-rsvp-decline')),
        roles: allRoles,
      ),
      UiControl(
        'RSVP: coming',
        () => find.byKey(const ValueKey('match-rsvp-accept')),
        roles: allRoles,
      ),
      UiControl(
        'week strip',
        () => find.byKey(const ValueKey('home-week-strip')),
        roles: allRoles,
        tappable: false,
      ),
      UiControl(
        'open the event',
        () => find.byKey(const ValueKey('home-open-event')),
        roles: allRoles,
      ),
    ],
  ));
}
