// What the fine box tab offers each role. See test/ui_contract/README.md.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';
import 'support/test_roles.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

final _menu = find.byTooltip(da.fineAdministration);

Future<void> _openMenu(WidgetTester tester, String item) async {
  await tapAndSettle(tester, _menu);
  await tapAndSettle(tester, _key('fine-menu-$item'));
}

void main() {
  setUpScreenContracts();

  // Everybody sees what they owe and what is in the box. Players then see
  // the others' fines; fine managers see who still has to pay, remind them,
  // mark fines as paid, give new ones and open the administration menu.
  testScreenContract(ScreenContract(
    name: 'fine_box',
    location: AppRouter.fineBox,
    controls: [
      UiControl('pay what I owe', () => _key('fine-pay'), roles: allRoles),
      UiControl(
        'what is in the box',
        () => find.text(da.fineTeamBox),
        roles: allRoles,
        tappable: false,
      ),
      UiControl('give a fine', () => _key('fine-box-add'), roles: fineManagers),
      UiControl('administration', () => _menu, roles: fineManagers),
      UiControl(
        'my own fines',
        () => find.text(da.fineYours),
        roles: playerOnly,
        tappable: false,
        scrollIntoView: true,
      ),
      UiControl(
        'the others\' fines',
        () => find.text(da.fineOthers),
        roles: playerOnly,
        tappable: false,
        scrollIntoView: true,
      ),
      UiControl(
        'remind a player',
        () => find.text(da.fineRemind),
        roles: fineManagers,
        scrollIntoView: true,
      ),
      UiControl(
        'see all fines',
        () => find.text(da.fineBoxSeeAll),
        roles: allRoles,
        scrollIntoView: true,
      ),
      UiControl(
        'mark a fine as paid',
        () => find.text(da.fineMarkPaidShort),
        roles: fineManagers,
        scrollIntoView: true,
      ),
    ],
  ));

  // A new box: nobody has had a fine yet.
  testScreenContract(ScreenContract(
    name: 'fine_box_empty',
    location: AppRouter.fineBox,
    roles: const {TestRole.player, TestRole.teamLeader},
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
    controls: [
      UiControl(
        'debt free',
        () => find.text(da.fineBoxDebtFreeTitle),
        roles: allRoles,
        tappable: false,
      ),
      UiControl('pay what I owe', () => _key('fine-pay'), roles: const {}),
      UiControl('see all fines', () => find.text(da.fineBoxSeeAll),
          roles: const {}),
    ],
  ));

  // Behind "…". Only leaders decide who the fine admins are.
  testScreenContract(ScreenContract(
    name: 'fine_box_menu',
    location: AppRouter.fineBox,
    roles: fineManagers,
    open: (tester, _) => tapAndSettle(tester, _menu),
    controls: [
      for (final item in ['link', 'types', 'deposit', 'withdraw', 'spending'])
        UiControl(item, () => _key('fine-menu-$item'), roles: fineManagers),
      UiControl('admins', () => _key('fine-menu-admins'), roles: leaders),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_box_types',
    location: AppRouter.fineBox,
    roles: const {TestRole.fineAdmin},
    open: (tester, _) async {
      await _openMenu(tester, 'types');
      await tapAndSettle(tester, _key('fine-type-1'));
    },
    controls: [
      UiControl('cheaper', () => find.byTooltip(da.finePriceLess),
          roles: fineManagers),
      UiControl('dearer', () => find.byTooltip(da.finePriceMore),
          roles: fineManagers),
      UiControl('delete type', () => _key('delete-fine-type-1'),
          roles: fineManagers),
      UiControl('new type', () => _key('new-fine-type'),
          roles: fineManagers, scrollIntoView: true),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_box_link',
    location: AppRouter.fineBox,
    roles: const {TestRole.fineAdmin},
    open: (tester, _) => _openMenu(tester, 'link'),
    controls: [
      UiControl('the link', () => _key('mobile-pay-link'), roles: fineManagers),
      UiControl('close', () => _key('fine-page-close'), roles: fineManagers),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_box_admins',
    location: AppRouter.fineBox,
    roles: leaders,
    open: (tester, _) => _openMenu(tester, 'admins'),
    controls: [
      UiControl('a player', () => _key('fine-admin-4'), roles: leaders),
      UiControl('close', () => _key('fine-page-close'), roles: leaders),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'give_fines',
    location: AppRouter.fineBox,
    roles: const {TestRole.fineAdmin},
    open: (tester, _) async {
      await tapAndSettle(tester, _key('fine-box-add'));
      await tapAndSettle(tester, _key('give-fine-type-1'));
      await tapAndSettle(tester, _key('give-1-4'));
    },
    controls: [
      UiControl('a player', () => _key('give-1-5'), roles: fineManagers),
      UiControl('the match', () => _key('give-fines-match'),
          roles: fineManagers),
      UiControl('a note', () => _key('give-fines-note'), roles: fineManagers),
      UiControl('new type', () => _key('give-fines-new-type'),
          roles: fineManagers),
      UiControl('give', () => _key('give-fines'), roles: fineManagers),
    ],
  ));

  testScreenContract(ScreenContract(
    name: 'fine_pay',
    location: AppRouter.fineBox,
    roles: const {TestRole.player, TestRole.fineAdmin},
    open: (tester, _) => tapAndSettle(tester, _key('fine-pay')),
    controls: [
      UiControl('choose a fine', () => _key('pay-fine-1'), roles: allRoles),
      UiControl('add the missing link', () => find.text(da.mobilePayBoxAdd),
          roles: fineManagers),
      UiControl('paid in cash', () => _key('fine-pay-cash'), roles: allRoles),
    ],
  ));
}
