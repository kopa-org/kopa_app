// What a match's details page offers each role. See
// test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import '../support/match_setup.dart';
import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/screen_contract.dart';
import 'support/test_roles.dart';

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
      // Line-up, result and delete: every member, by decision (README "Role
      // decisions").
      UiControl(
        'match actions menu',
        () => find.byKey(const ValueKey('match-actions-menu')),
        roles: allRoles,
      ),
      // Everybody may add a loan player.
      UiControl(
        'add loan player',
        () => find.byKey(const ValueKey('match-add-external-player')),
        roles: allRoles,
        scrollIntoView: true,
      ),
      UiControl(
        'nudge the players who have not answered',
        () => find.byKey(const ValueKey('match-nudge')),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'manage recurring tasks',
        () => find.text(da.matchTasksManage),
        roles: leaders,
        scrollIntoView: true,
      ),
    ],
  ));

  // The leader picks, and has picked a team without showing it yet. Only
  // leaders may see that.
  testScreenContract(ScreenContract(
    name: 'match_details_hidden_team',
    location: AppRouter.matchDetailsPath(104),
    fixtures: _hiddenTeam,
    controls: [
      UiControl(
        'edit the team',
        () => find.byKey(const ValueKey('match-pick-team')),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'show the team to everybody',
        () => find.byKey(const ValueKey('match-show-team')),
        roles: leaders,
        scrollIntoView: true,
      ),
      UiControl(
        'only leaders see this',
        () => find.text(da.matchTeamLeadersOnly),
        roles: leaders,
        scrollIntoView: true,
        tappable: false,
      ),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'pick_team',
    location: AppRouter.matchDetailsPath(104),
    fixtures: _hiddenTeam,
    roles: leaders,
    open: (tester, role) async {
      final pick = find.byKey(const ValueKey('match-pick-team'));
      await tester.ensureVisible(pick);
      await settle(tester, duration: const Duration(seconds: 1));
      await tapAndSettle(tester, pick);
    },
    controls: [
      UiControl(
        'close',
        () => find.byKey(const ValueKey('match-editor-close')),
        roles: leaders,
      ),
      UiControl(
        'pick everybody',
        () => find.byKey(const ValueKey('pick-team-all')),
        roles: leaders,
      ),
      UiControl(
        'show the team',
        () => find.byKey(const ValueKey('pick-team-visible')),
        roles: leaders,
      ),
      UiControl(
        'save',
        () => find.byKey(const ValueKey('pick-team-save')),
        roles: leaders,
      ),
    ],
  ));
}

void _hiddenTeam(FakeBackend backend, TestRole role) => MatchSetup(
      MatchSetup.leaderPicks,
      going: {mads: true, ...all(seven), bo: false},
      isLeader: leaders.contains(role),
    ).install(backend);
