import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/l10n/app_localizations_da.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_fine_details.dart';
import 'package:kopa/page/team_fines/fine_history_page.dart';
import 'package:kopa/theme/app_theme.dart';

final _now = DateTime(2026, 1, 10);

void main() {
  test('collected ignores spending from the box', () {
    final fineBox = _fineBox(current: 100, withdrawn: 300, owed: 50);
    expect(fineBox.collectedAmount, 400);
    expect(fineBox.totalAmount, 450);
  });

  test('the paid share counts fines, not deposits or spending', () {
    // Fines for 75 kr, 50 of them paid. A 200 kr deposit and a 300 kr
    // withdrawal move the box, but not how much of the fines is paid.
    final fineBox = _fineBox(current: 100, withdrawn: 300, owed: 25);
    expect(fineBox.finesAmount, 75);
    expect(fineBox.paidFinesAmount, 50);
    expect(fineBox.paidShare, closeTo(2 / 3, 0.0001));

    final empty = FineBoxDetails(
      id: 1,
      currentAmount: 200,
      totalOwedAmount: 0,
      createdAt: _now,
      updatedAt: _now,
      userFineDetails: const [],
    );
    expect(empty.paidShare, 0);
  });

  test('fines are newest first and debts largest first', () {
    final fineBox = _box([
      _userFines(1, 'Anna', [
        _fine(1, 'For sent', 25, paid: false, daysAgo: 3),
        _fine(4, 'Glemt', 10, paid: true, daysAgo: 1),
      ]),
      _userFines(2, 'Bo', [_fine(2, 'Trøje', 50, paid: true, daysAgo: 2)]),
      _userFines(3, 'Carl', [
        _fine(3, 'Gult kort', 50, paid: false, daysAgo: 4),
        _fine(5, 'For sent', 25, paid: false, daysAgo: 5),
      ]),
    ]);
    expect(
        [for (final entry in fineBox.entries) entry.fine.id], [4, 2, 1, 3, 5]);
    expect([for (final debt in fineBox.debts) (debt.user.name, debt.amount)],
        [('Carl', 75), ('Anna', 25)]);
  });

  testWidgets('one player\'s history shows only their fines', (tester) async {
    await _pump(tester, _Server(_fineBox()), userId: 2);
    expect(find.textContaining('Trøje'), findsOneWidget);
    expect(find.textContaining('For sent'), findsNothing);
  });

  testWidgets('players see the others\' fines without their own',
      (tester) async {
    await _pump(tester, _Server(_fineBox()),
        canManage: false, othersOnly: true);
    expect(find.textContaining('Trøje'), findsOneWidget);
    expect(find.textContaining('For sent'), findsNothing);
  });

  testWidgets('tapping a fine shows its match and note', (tester) async {
    final fineBox = _box([
      _userFines(3, 'Carl', [
        _fine(
          3,
          'Gult kort',
          50,
          paid: false,
          note: 'Brokkede sig til dommeren',
          match: FineMatch(id: 7, opponent: 'Boldklubben', date: _now),
        ),
      ]),
    ]);
    await _pump(tester, _Server(fineBox), canManage: false);

    await tester.tap(find.byKey(const ValueKey('fine-row-3')));
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('fine-detail-3'));
    expect(sheet, findsOneWidget);
    for (final text in ['Carl', 'Ikke betalt', 'Brokkede sig til dommeren']) {
      expect(find.descendant(of: sheet, matching: find.text(text)),
          findsOneWidget);
    }
    expect(
      find.descendant(
          of: sheet, matching: find.textContaining('mod Boldklubben')),
      findsOneWidget,
    );
    // Players can look, not change anything.
    expect(find.byKey(const ValueKey('delete-fine-3')), findsNothing);
    expect(find.byKey(const ValueKey('fine-detail-mark-paid')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unpaid fine is deleted after confirmation', (tester) async {
    final server = _Server(_fineBox());
    await _pump(tester, server);
    Future<void> openAndDelete() async {
      await tester.tap(find.byKey(const ValueKey('fine-row-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('delete-fine-1')));
      await tester.pumpAndSettle();
    }

    await openAndDelete();
    await tester.tap(find.text('Annuller'));
    await tester.pumpAndSettle();
    expect(server.deleted, isEmpty);

    await openAndDelete();
    await tester.tap(find.text('Slet bøde').last);
    await tester.pumpAndSettle();
    expect(server.deleted, [1]);
    expect(server.loads, 2);
    expect(find.text(_da.fineBoxDeleteFailed), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a paid fine cannot be deleted or paid again', (tester) async {
    await _pump(tester, _Server(_fineBox()));
    expect(find.byKey(const ValueKey('mark-paid-fine-2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('fine-row-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('fine-detail-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('delete-fine-2')), findsNothing);
    expect(find.byKey(const ValueKey('fine-detail-mark-paid')), findsNothing);
  });

  testWidgets('fine admins mark another player\'s fine as paid',
      (tester) async {
    final server = _Server(_fineBox());
    await _pump(tester, server);

    // "Mark all" is per player only.
    expect(find.byKey(const ValueKey('mark-all-fines-paid')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('mark-paid-fine-1')));
    await tester.pumpAndSettle();
    expect(
      find.text(
          'Markér For sent for Anna som betalt? Beløbet lægges i bødekassen.'),
      findsOneWidget,
    );
    expect(server.paid, isEmpty);
    await tester.tap(find.text('Markér som betalt').last);
    await tester.pumpAndSettle();

    expect(server.paid, [
      [1]
    ]);
    expect(server.loads, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a fine that could not be marked says so and can be retried',
      (tester) async {
    final server = _Server(_fineBox())..fail = true;
    await _pump(tester, server);
    await tester.tap(find.byKey(const ValueKey('mark-paid-fine-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Markér som betalt').last);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(_da.fineBoxMarkPaidFailed), findsOneWidget);
    expect(find.byKey(const ValueKey('mark-paid-fine-1')), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 6));
  });

  testWidgets('a player\'s history marks all their unpaid fines paid',
      (tester) async {
    final server = _Server(_box([
      _userFines(1, 'Anna', [
        _fine(1, 'For sent', 25, paid: false),
        _fine(3, 'Trøje', 50, paid: false),
        _fine(4, 'Glemt', 10, paid: true),
      ]),
    ]));
    await _pump(tester, server, userId: 1);

    await tester.tap(find.byKey(const ValueKey('mark-all-fines-paid')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Markér som betalt').last);
    await tester.pumpAndSettle();

    expect(server.paid.single..sort(), [1, 3]);
  });

  testWidgets('players without management rights cannot change fines',
      (tester) async {
    await _pump(tester, _Server(_fineBox()), canManage: false);
    expect(find.byKey(const ValueKey('fine-row-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('mark-paid-fine-1')), findsNothing);
  });
}

final _da = AppLocalizationsDa();

/// Answers for the server and remembers what it was asked to do.
class _Server {
  _Server(this.fineBox);

  final FineBoxDetails fineBox;
  final paid = <List<int>>[];
  final deleted = <int>[];
  int loads = 0;
  bool fail = false;

  late final cubit = FineBoxCubit(
    loadFineBox: () async {
      loads++;
      return fineBox;
    },
    loadFineTypes: () async => const [],
    markPaid: (ids) async {
      if (fail) throw Exception('offline');
      paid.add([...ids]);
    },
    deleteFine: (id) async => deleted.add(id),
    dataChanges: const Stream.empty(),
  );
}

/// The signed-in user is Anna, player 1.
Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  int? userId,
  bool canManage = true,
  bool othersOnly = false,
}) async {
  addTearDown(server.cubit.close);
  await server.cubit.loadFineBox();
  await tester.pumpWidget(_app(FineHistoryPage(
    cubit: server.cubit,
    title: 'Alle bøder',
    userId: userId,
    currentUserId: 1,
    canManage: canManage,
    othersOnly: othersOnly,
  )));
  await tester.pumpAndSettle();
}

FineBoxDetails _box(List<UserFineDetails> fines) => FineBoxDetails(
      id: 1,
      currentAmount: 0,
      totalOwedAmount: 0,
      createdAt: _now,
      updatedAt: _now,
      userFineDetails: fines,
    );

Widget _app(Widget home) => MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

FineBoxDetails _fineBox({
  double current = 0,
  double withdrawn = 0,
  double owed = 0,
}) {
  return FineBoxDetails(
    id: 1,
    currentAmount: current,
    totalOwedAmount: owed,
    createdAt: _now,
    updatedAt: _now,
    withdrawals: [
      if (withdrawn > 0)
        FineBoxWithdrawal(id: 1, amount: withdrawn, createdAt: _now),
    ],
    userFineDetails: [
      _userFines(2, 'Bo', [_fine(2, 'Trøje', 50, paid: true)]),
      _userFines(1, 'Anna', [_fine(1, 'For sent', 25, paid: false)]),
    ],
  );
}

UserFineDetails _userFines(int id, String name, List<FineDetails> fines) {
  return UserFineDetails(
    id: id,
    userDetails: UserDetails(
      id: id,
      name: name,
      email: '$name@example.com',
      isTeamOwner: false,
      roleId: 1,
      createdAt: _now,
      updatedAt: _now,
      teamDetails: null,
    ),
    fineDetailsList: fines,
  );
}

FineDetails _fine(
  int id,
  String title,
  int amount, {
  required bool paid,
  String? note,
  FineMatch? match,
  int daysAgo = 0,
}) {
  return FineDetails(
    note: note,
    match: match,
    id: id,
    fineTypeDetails: FineTypeDetails(
      id: id,
      title: title,
      defaultAmount: amount,
      createdAt: _now,
      updatedAt: _now,
    ),
    owedAmount: amount,
    hasBeenPaid: paid,
    createdAt: _now.subtract(Duration(days: daysAgo)),
    updatedAt: _now,
  );
}
