// What the fine box tab offers each role. See test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';
import 'support/test_roles.dart';

Finder _segment(String name) => find.byKey(ValueKey('fine-box-segment-$name'));

final _add = find.byKey(const ValueKey('fine-box-add'));

void main() {
  setUpScreenContracts();

  // Players land on their own fines; fine admins and leaders on the team
  // overview. Only fine admins and leaders get the fine types tab.
  testScreenContract(ScreenContract(
    name: 'fine_box',
    location: AppRouter.fineBox,
    controls: [
      UiControl(
        'my fines heading (players start on their own fines)',
        () => find.text(da.fineBoxMyFines),
        roles: playerOnly,
        tappable: false,
      ),
      UiControl('overview tab', () => _segment('overview'), roles: allRoles),
      UiControl('my fines tab', () => _segment('personal'), roles: allRoles),
      UiControl(
        'fine types tab',
        () => _segment('fineTypes'),
        roles: fineManagers,
      ),
    ],
  ));

  // Everybody can see the team overview; only fine admins and leaders can
  // give fines or move money, and only leaders set up MobilePay.
  testScreenContract(ScreenContract(
    name: 'fine_box_overview',
    location: AppRouter.fineBox,
    open: (tester, _) => tapAndSettle(tester, _segment('overview')),
    controls: [
      UiControl(
        'see all players\' fines',
        () => find.text(da.fineBoxHeroSeePlayers),
        roles: allRoles,
      ),
      // Giving fines, deposits and withdrawals sit behind one "+" (iOS:
      // header button with an action sheet, Android: floating button).
      UiControl(
        'add (give fine, deposit, withdraw)',
        () => _add,
        roles: fineManagers,
      ),
      UiControl(
        'add MobilePay Box link',
        () => find.text(da.mobilePayBoxAdd),
        roles: leaders,
        scrollIntoView: true,
      ),
    ],
  ));

  // A new box: no breakdown of zeros, but the way in to the players' fines.
  testScreenContract(ScreenContract(
    name: 'fine_box_overview_empty',
    location: AppRouter.fineBox,
    roles: const {TestRole.teamLeader},
    fixtures: (backend, _) => backend.get(
      '/fine/fine_box',
      (_) => {
        'fine_box': {
          'id': 1,
          'mobilepay_box_id': null,
          'current_amount': 0,
          'total_owed_amount': 0,
          'user_fine_details': <dynamic>[],
          'withdrawals': <dynamic>[],
          'created_at': '2026-01-01T12:00:00Z',
          'updated_at': '2026-01-01T12:00:00Z',
        },
      },
    ),
    open: (tester, _) => tapAndSettle(tester, _segment('overview')),
    controls: [
      UiControl(
        'see all players\' fines',
        () => find.text(da.fineBoxHeroSeePlayers),
        roles: allRoles,
      ),
      UiControl(
        'collected and outstanding',
        () => find.text(da.fineBoxCollected),
        roles: const {},
      ),
    ],
  ));

  // The overview's "+" opened: what a fine manager can add.
  testScreenContract(ScreenContract(
    name: 'fine_box_add_menu',
    location: AppRouter.fineBox,
    roles: fineManagers,
    open: (tester, _) async {
      await tapAndSettle(tester, _segment('overview'));
      await tapAndSettle(tester, _add);
    },
    controls: [
      UiControl(
        'give fine',
        () => find.text(da.fineBoxGiveFine),
        roles: fineManagers,
      ),
      UiControl(
        'deposit',
        () => find.text(da.fineBoxDeposit),
        roles: fineManagers,
      ),
      UiControl(
        'withdraw',
        () => find.text(da.fineBoxWithdraw),
        roles: fineManagers,
      ),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_box_personal',
    location: AppRouter.fineBox,
    open: (tester, _) => tapAndSettle(tester, _segment('personal')),
    controls: [
      UiControl(
        'select all unpaid fines',
        () => find.text(da.fineBoxSelectAll),
        roles: allRoles,
        scrollIntoView: true,
      ),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_box_fine_types',
    location: AppRouter.fineBox,
    roles: fineManagers,
    open: (tester, _) => tapAndSettle(tester, _segment('fineTypes')),
    controls: [
      UiControl(
        'create fine type',
        () => find.byKey(const ValueKey('create-fine-type-fab')),
        roles: fineManagers,
      ),
    ],
  ));
}
