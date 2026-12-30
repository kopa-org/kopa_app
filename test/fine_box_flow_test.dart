// The fine box in the real app, down to what is sent to the server.
import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/team_fines/deposit_modal.dart';
import 'package:kopa/page/team_fines/withdraw_modal.dart';

import 'ui_contract/support/app_harness.dart';
import 'ui_contract/support/device_profiles.dart';
import 'ui_contract/support/fixtures.dart';
import 'ui_contract/support/screen_contract.dart';
import 'ui_contract/support/test_roles.dart';

Finder _key(String key) => find.byKey(ValueKey(key));

final _menu = find.byTooltip(da.fineAdministration);

/// Every write the app sent, as `METHOD /path body`.
final _writes = <String>[];

Object? Function(http.Request) _answer(Object? Function() body) => (request) {
      final path = request.url.path.replaceFirst('/api', '');
      _writes.add('${request.method} $path ${request.body}'.trim());
      return body();
    };

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await settle(tester, duration: const Duration(seconds: 1));
}

Future<void> _openMenu(WidgetTester tester, String item) async {
  await _tap(tester, _menu);
  await _tap(tester, _key('fine-menu-$item'));
}

/// The body as sent: form fields or JSON.
dynamic _body(String write) {
  final body = write.split(' ').skip(2).join(' ');
  return body.startsWith('{') ? jsonDecode(body) : Uri.splitQueryString(body);
}

void main() {
  setUpScreenContracts();
  setUp(_writes.clear);

  void flow(
    String description,
    TestRole role,
    Future<void> Function(WidgetTester tester) run, {
    void Function()? fixtures,
    DeviceProfile device = DeviceProfile.iPhone15,
  }) =>
      testWidgets(description, (tester) async {
        seedDefaultFixtures(backend, role);
        fixtures?.call();
        await pumpKopaApp(
          tester,
          user: role.user,
          device: device,
          location: AppRouter.fineBox,
        );
        await run(tester);
        expect(backend.unhandled, isEmpty);
        expect(backend.handlerErrors, isEmpty);
        expect(tester.takeException(), isNull);
        // Let messages time out.
        await settle(tester, duration: const Duration(seconds: 6));
      }, variant: DeviceVariant([device]));

  flow('players see the others\' fines and nothing to manage', TestRole.player,
      (tester) async {
    expect(find.text(da.fineOthers), findsOneWidget);
    expect(find.text(da.fineYours), findsOneWidget);
    expect(find.text(da.fineOthersOwing), findsNothing);
    expect(find.text(da.fineRemind), findsNothing);
    expect(find.text(da.fineMarkPaidShort), findsNothing);
    expect(_menu, findsNothing);
    expect(_key('fine-box-add'), findsNothing);
  });

  flow('"Påmind" is sent once and then says so', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _key('remind-4'));
    expect(_writes, ['POST /fine/users/4/remind']);
    expect(
      find.descendant(
          of: _key('remind-4'), matching: find.text(da.fineReminded)),
      findsOneWidget,
    );
    await _tap(tester, _key('remind-4'));
    expect(_writes, hasLength(1));
  }, fixtures: () {
    DateTime? remindedAt;
    // The fine box is fetched again after the write, and knows about it.
    backend
      ..get('/fine/fine_box', (_) => _boxWithAhmed(remindedAt))
      ..post('/fine/users/:id/remind', _answer(() {
        remindedAt = DateTime.now();
        return {'reminded_at': remindedAt!.toUtc().toIso8601String()};
      }));
  });

  flow('a reminder that could not be sent says so', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _key('remind-4'));
    expect(find.text(da.fineRemindFailed), findsOneWidget);
    expect(
      find.descendant(of: _key('remind-4'), matching: find.text(da.fineRemind)),
      findsOneWidget,
    );
  }, fixtures: () {
    backend.post('/fine/users/:id/remind', (_) => http.Response('{}', 500));
  });

  flow('marking a fine paid asks first and sends that fine', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _key('mark-paid-fine-3'));
    expect(_writes, isEmpty);
    await _tap(tester, find.text(da.fineBoxMarkPaid).last);
    expect(_body(_writes.single), {
      'user_fine_ids': [3]
    });
  }, fixtures: () {
    backend.post('/fine/users/mark_paid', _answer(() => {'message': 'ok'}));
  });

  flow('several fines are given at once and can be taken back',
      TestRole.fineAdmin, (tester) async {
    await _tap(tester, _key('fine-box-add'));
    expect(find.text(da.fineGivePickFine), findsOneWidget);
    await _tap(tester, _key('give-fine-type-3'));
    expect(find.text(da.fineGivePickPlayers), findsOneWidget);
    await _tap(tester, _key('give-3-4'));
    await _tap(tester, _key('give-fine-type-2'));
    await _tap(tester, _key('give-2-1'));
    await _tap(tester, _key('give-2-5'));
    expect(
        find.text(da.fineGiveButton(3, da.amountKroner(200))), findsOneWidget);
    await _tap(tester, _key('give-fines'));

    // Linked to the match two days ago, which is suggested by itself.
    Map<String, String> fine(String user, String type, String amount) => {
          'user_id': user,
          'fine_type_id': type,
          'owed_amount': amount,
          'event_id': '102',
        };
    expect([
      for (final write in _writes)
        jsonDecode(_body(write)['create_user_fines_command'] as String),
    ], [
      [fine('1', '2', '50'), fine('5', '2', '50')],
      [fine('4', '3', '100')],
    ]);
    expect(find.text(da.fineGivenTitle(3)), findsOneWidget);

    _writes.clear();
    await _tap(tester, _key('give-fines-undo'));
    expect(_writes, [
      'DELETE /fine/users/100',
      'DELETE /fine/users/101',
      'DELETE /fine/users/102',
    ]);
    // Back where the choice was made, still chosen.
    expect(
        find.text(da.fineGiveButton(3, da.amountKroner(200))), findsOneWidget);
  }, fixtures: () {
    var id = 100;
    var request = 0;
    backend
      ..post('/fine/users', _answer(() {
        request++;
        return [for (var i = 0; i < (request == 1 ? 2 : 1); i++) id++];
      }))
      ..delete('/fine/users/:id', _answer(() => {'message': 'ok'}));
  });

  flow('undoing a fine that is already gone counts as undone',
      TestRole.fineAdmin, (tester) async {
    await _tap(tester, _key('fine-box-add'));
    await _tap(tester, _key('give-fine-type-3'));
    await _tap(tester, _key('give-3-4'));
    await _tap(tester, _key('give-fines'));
    await _tap(tester, _key('give-fines-undo'));
    expect(find.text(da.fineGivenTitle(1)), findsNothing);
    expect(
        find.text(da.fineGiveButton(1, da.amountKroner(100))), findsOneWidget);
  }, fixtures: () {
    backend
      ..post('/fine/users', _answer(() => [100]))
      ..delete('/fine/users/:id', (_) => http.Response('{}', 404));
  });

  flow('two quick taps deposit once, and a failure says so', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _menu);
    await _tap(tester, _key('fine-menu-deposit'));
    await tester.enterText(find.byType(CupertinoTextField), '100');
    await tester.pump();
    final save = find.text(da.matchTasksSave);
    await tester.tap(save);
    await tester.tap(save);
    await settle(tester);
    expect(_writes, hasLength(1));
    expect(find.text(da.fineBoxDepositFailed), findsOneWidget);
    expect(find.text('100'), findsOneWidget);
  }, fixtures: () {
    backend.post('/fine/fine_box/deposit', (request) {
      _writes.add('POST ${request.url.path}');
      return http.Response('{}', 500);
    });
  });

  flow('the deposit sheet can be closed without saving', TestRole.fineAdmin,
      (tester) async {
    await _openMenu(tester, 'deposit');
    expect(find.byType(DepositModal), findsOneWidget);
    await _tap(tester, find.byIcon(CupertinoIcons.clear));
    expect(tester.takeException(), isNull);
    expect(find.byType(DepositModal), findsNothing);
    expect(_writes, isEmpty);
  });

  flow('the withdraw sheet has no yellow underlines', TestRole.fineAdmin,
      (tester) async {
    await _openMenu(tester, 'withdraw');
    final title = tester.widget<RichText>(find.descendant(
      of: find.descendant(
        of: find.byType(WithdrawModal),
        matching: find.text(da.fineBoxWithdrawTitle),
      ),
      matching: find.byType(RichText),
    ));
    expect(title.text.style?.decoration, isNot(TextDecoration.underline));
  });

  flow('a new fine type from "Giv bøder" can be given right away',
      TestRole.fineAdmin, (tester) async {
    await _tap(tester, _key('fine-box-add'));
    await _tap(tester, _key('give-fines-new-type'));
    await tester.enterText(_key('new-fine-type-title'), 'Selvmål');
    await tester.pump();
    await _tap(tester, _key('add-fine-type'));
    expect(_body(_writes.single), {'title': 'Selvmål', 'default_amount': '25'});
    await _tap(tester, _key('fine-page-close').last);
    expect(_key('give-fine-type-9'), findsOneWidget);
  }, fixtures: () {
    final types = [_type(1, 'For sent til træning', 25)];
    backend
      ..get('/fine/types', (_) => {'types': types})
      ..post('/fine/type', _answer(() {
        types.add(_type(9, 'Selvmål', 25));
        return {'message': 'ok'};
      }));
  });

  flow('a changed price is sent as one request', TestRole.fineAdmin,
      (tester) async {
    await _openMenu(tester, 'types');
    await _tap(tester, _key('fine-type-1'));
    await tester.tap(find.byTooltip(da.finePriceMore));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip(da.finePriceMore));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(_writes, ['PATCH /fine/type/1 {"default_amount":35}']);
  }, fixtures: () {
    backend.patch('/fine/type/:id',
        _answer(() => {'type': _type(1, 'For sent til træning', 35)}));
  });

  flow('leaders choose the fine admins, but not away a leader',
      TestRole.teamLeader, (tester) async {
    await _openMenu(tester, 'admins');
    Finder toggle(int id) => find.descendant(
        of: _key('fine-admin-$id'), matching: find.byType(Switch));
    expect(tester.widget<Switch>(toggle(3)).value, isTrue);
    expect(tester.widget<Switch>(toggle(4)).value, isFalse);
    // Sofie is team leader: always on.
    expect(tester.widget<Switch>(toggle(2)).value, isTrue);
    expect(tester.widget<Switch>(toggle(2)).onChanged, isNull);

    await _tap(tester, _key('fine-admin-2'));
    expect(_writes, isEmpty);
    await _tap(tester, _key('fine-admin-4'));
    expect(_writes,
        ['PATCH /teams/10/members/4/fine_admin {"is_fine_admin":true}']);
    expect(tester.widget<Switch>(toggle(4)).value, isTrue);

    // This one is refused, so the switch goes back.
    await _tap(tester, _key('fine-admin-3'));
    expect(_writes.last,
        'PATCH /teams/10/members/3/fine_admin {"is_fine_admin":false}');
    expect(find.text(da.fineAdminsSaveFailed), findsOneWidget);
    expect(tester.widget<Switch>(toggle(3)).value, isTrue);
  }, fixtures: () {
    backend
      ..patch('/teams/10/members/4/fine_admin', _answer(() => {'user': _ahmed}))
      ..patch('/teams/10/members/3/fine_admin',
          _answer(() => http.Response('{}', 500)));
  });

  flow('fine admins who are not leaders cannot choose fine admins',
      TestRole.fineAdmin, (tester) async {
    await _tap(tester, _menu);
    expect(_key('fine-menu-link'), findsOneWidget);
    expect(_key('fine-menu-types'), findsOneWidget);
    expect(_key('fine-menu-admins'), findsNothing);
  });

  flow('a player pays the chosen fines in cash', TestRole.player,
      (tester) async {
    await _tap(tester, _key('fine-pay'));
    // No link yet: players are told who can add it.
    expect(find.text(da.mobilePayBoxOwnerRequired), findsOneWidget);
    expect(find.text(da.mobilePayBoxAdd), findsNothing);
    // Nothing chosen, nothing to pay.
    await _tap(tester, _key('pay-fine-1'));
    await _tap(tester, _key('fine-pay-cash'));
    expect(_writes, isEmpty);
    await _tap(tester, _key('pay-fine-1'));
    await _tap(tester, _key('fine-pay-cash'));
    expect(_writes, hasLength(1));
    expect(_writes.single, contains('POST /fine/fine_box/deposit'));
    expect(_body(_writes.single), {
      'fine_box_id': '1',
      'amount_to_deposit': '25',
      'user_fine_ids': '["1"]',
    });
    expect(_key('fine-pay-cash'), findsNothing);
  }, fixtures: () {
    backend.post('/fine/fine_box/deposit', _answer(() => {'message': 'ok'}));
  });

  flow('a fine manager without a link is sent on to add it', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _key('fine-pay'));
    await _tap(tester, find.text(da.mobilePayBoxAdd));
    expect(_key('mobile-pay-link'), findsOneWidget);
  });

  flow('deposit, withdraw and spending are in the menu', TestRole.fineAdmin,
      (tester) async {
    await _tap(tester, _menu);
    for (final action in ['deposit', 'withdraw', 'spending']) {
      expect(_key('fine-menu-$action'), findsOneWidget);
    }
    await _tap(tester, _key('fine-menu-spending'));
    expect(find.text(da.fineSpendingEmpty), findsOneWidget);
  }, fixtures: () => backend.get('/fine/fine_box', (_) => _boxWithAhmed(null)));

  flow('five who owe the most are shown until "Se alle"', TestRole.fineAdmin,
      (tester) async {
    expect(_key('debt-17'), findsOneWidget);
    expect(_key('debt-13'), findsOneWidget);
    expect(_key('debt-12'), findsNothing);
    await _tap(tester, find.text(da.fineBoxSeeAll).first);
    expect(_key('debt-11'), findsOneWidget);
    await _tap(tester, find.text(da.fineShowFewer));
    expect(_key('debt-11'), findsNothing);
  }, fixtures: () {
    final box = _boxWithAhmed(null);
    final ahmed = (box['fine_box']['user_fine_details'] as List).single;
    final fine = (ahmed['fine_details_list'] as List).single;
    box['fine_box']['user_fine_details'] = [
      for (var i = 1; i <= 7; i++)
        {
          'id': i,
          'user_details': {..._ahmed, 'id': 10 + i},
          'fine_details_list': [
            {...fine, 'id': 20 + i, 'owed_amount': i * 25},
          ],
        },
    ];
    backend.get('/fine/fine_box', (_) => box);
  });

  for (final role in [TestRole.player, TestRole.fineAdmin]) {
    flow('nobody owes anything (${role.name})', role, (tester) async {
      expect(find.text(da.fineBoxDebtFreeTitle), findsOneWidget);
      expect(_key('fine-pay'), findsNothing);
      expect(find.text(da.fineOthersPaid),
          role == TestRole.fineAdmin ? findsOneWidget : findsNothing);
    }, fixtures: () {
      backend.get('/fine/fine_box', (_) => _boxWithAhmed(null, paid: true));
    });
  }

  for (final role in [TestRole.player, TestRole.teamLeader]) {
    for (final device in DeviceProfile.all) {
      flow(
          'large text fits (${role.name}, ${device.name})',
          role,
          (tester) async {
            tester.platformDispatcher.textScaleFactorTestValue = 2;
            addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue);
            await settle(tester, duration: const Duration(seconds: 1));
            for (var i = 0; i < 4; i++) {
              expect(tester.takeException(), isNull);
              await tester.dragFrom(
                  device.size.center(Offset.zero), const Offset(0, -350));
              await settle(tester, duration: const Duration(milliseconds: 600));
            }
            if (role == TestRole.player) return;
            await tester.dragFrom(
                device.size.center(Offset.zero), const Offset(0, 3000));
            await settle(tester);

            for (final item in ['types', 'link', 'admins']) {
              await _openMenu(tester, item);
              if (item == 'types') await _tap(tester, _key('fine-type-1'));
              expect(tester.takeException(), isNull, reason: item);
              await _tap(tester, _key('fine-page-close'));
            }
            await _tap(tester, _key('fine-box-add'));
            await _tap(tester, _key('give-fine-type-1'));
            await _tap(tester, _key('give-1-4'));
            expect(tester.takeException(), isNull);
            await tester.tap(_key('give-fines'));
            await settle(tester, duration: const Duration(seconds: 1));
            expect(find.text(da.fineGivenTitle(1)), findsOneWidget);
          },
          device: device,
          fixtures: () {
            backend.post('/fine/users', (_) => [1]);
          });
    }
  }
}

const _stamp = '2025-01-01T12:00:00Z';

const _ahmed = {
  'id': 4,
  'name': 'Ahmed Angriber',
  'email': 'a@kopa.test',
  'is_team_owner': false,
  'role_id': 2,
  'created_at': _stamp,
  'updated_at': _stamp,
};

Map<String, dynamic> _type(int id, String title, int amount) => {
      'id': id,
      'title': title,
      'default_amount': amount,
      'created_at': _stamp,
      'updated_at': _stamp,
    };

Map<String, dynamic> _boxWithAhmed(DateTime? remindedAt, {bool paid = false}) =>
    {
      'fine_box': {
        'id': 1,
        'mobilepay_box_id': null,
        'current_amount': paid ? 100 : 0,
        'total_owed_amount': paid ? 0 : 100,
        'withdrawals': <dynamic>[],
        'created_at': _stamp,
        'updated_at': _stamp,
        'user_fine_details': [
          {
            'id': 2,
            'user_details': _ahmed,
            'fine_details_list': [
              {
                'id': 3,
                'fine_type_details': _type(3, 'Rødt kort', 100),
                'owed_amount': 100,
                'has_been_paid': paid,
                'reminded_at': remindedAt?.toUtc().toIso8601String(),
                'note': null,
                'created_at': _stamp,
                'updated_at': _stamp,
              },
            ],
          },
        ],
      },
    };
