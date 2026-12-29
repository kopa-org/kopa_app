import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/fine_details.dart';
import 'package:kopa/model/fine_entry.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/reminder_result.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/state/app_data_changes.dart';

final _now = DateTime(2026, 11, 29);

FineBoxDetails _fineBox(double amount) => FineBoxDetails(
      id: 1,
      currentAmount: amount,
      totalOwedAmount: 0,
      userFineDetails: const [],
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  late StreamController<AppDataChange> changes;

  setUp(() => changes = StreamController<AppDataChange>.broadcast());
  tearDown(() => changes.close());

  test('reloads when fines change elsewhere in the app', () async {
    var amount = 100.0;
    final cubit = FineBoxCubit(
      loadFineBox: () async => _fineBox(amount),
      loadFineTypes: () async => const [],
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);

    await cubit.load();
    expect(cubit.state.fineBox?.currentAmount, 100);

    // A fine given from a match page publishes a fines change.
    amount = 150;
    changes.add(AppDataChange.fines);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(cubit.state.status, FineBoxStatus.loaded);
    expect(cubit.state.fineBox?.currentAmount, 150);
  });

  test('ignores changes that do not touch fines', () async {
    var loads = 0;
    final cubit = FineBoxCubit(
      loadFineBox: () async {
        loads++;
        return _fineBox(100);
      },
      loadFineTypes: () async => const [],
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);

    await cubit.load();
    changes.add(AppDataChange.events);
    await Future<void>.delayed(const Duration(milliseconds: 400));

    expect(loads, 1);
  });

  test('a failed quiet refresh keeps the fine box on screen', () async {
    var fail = false;
    final cubit = FineBoxCubit(
      loadFineBox: () async {
        if (fail) throw Exception('offline');
        return _fineBox(100);
      },
      loadFineTypes: () async => const [],
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);

    await cubit.load();
    fail = true;
    await cubit.loadFineBox(showLoading: false);

    expect(cubit.state.status, FineBoxStatus.loaded);
    expect(cubit.state.fineBox?.currentAmount, 100);
  });

  test('marking paid twice sends one request', () async {
    final gate = Completer<void>();
    final sent = <List<int>>[];
    final cubit = FineBoxCubit(
      loadFineBox: () async => _fineBox(100),
      loadFineTypes: () async => const [],
      markPaid: (ids) {
        sent.add(ids);
        return gate.future;
      },
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);
    await cubit.load();

    final first = cubit.markPaid([7]);
    expect(cubit.state.savingFineIds, {7});
    expect(await cubit.markPaid([7]), isTrue);
    // "Mark all" must not take the one under way with it either.
    expect(await cubit.markPaid([7, 8]), isTrue);
    gate.complete();
    expect(await first, isTrue);

    expect(sent, [
      [7]
    ]);
    expect(cubit.state.savingFineIds, isEmpty);
  });

  test('a reminder counts for 24 hours, also one from the server', () async {
    final sentAt = DateTime(2026, 11, 29, 12);
    var sent = 0;
    final cubit = FineBoxCubit(
      loadFineBox: () async => _fineBox(100),
      loadFineTypes: () async => const [],
      remindUser: (_) async {
        sent++;
        return ReminderResult(sentAt: sentAt, wasSent: true);
      },
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);
    await cubit.load();
    final debt = _debt();
    expect(cubit.state.wasReminded(debt, sentAt), isFalse);

    expect(await cubit.remind(4), isTrue);
    expect(sent, 1);
    bool after(Duration time, [PlayerDebt? other]) =>
        cubit.state.wasReminded(other ?? debt, sentAt.add(time));
    expect(after(const Duration(hours: 23, minutes: 59)), isTrue);
    expect(after(const Duration(hours: 24)), isFalse);

    // Reminded by another fine admin: the fine box says so.
    await cubit.load();
    final reminded = _debt(remindedAt: sentAt);
    expect(after(const Duration(hours: 1), reminded), isTrue);
    expect(after(const Duration(hours: 25), reminded), isFalse);
  });

  test('a reminder that failed can be sent again', () async {
    final cubit = FineBoxCubit(
      loadFineBox: () async => _fineBox(100),
      loadFineTypes: () async => const [],
      remindUser: (_) async => throw Exception('offline'),
      dataChanges: changes.stream,
    );
    addTearDown(cubit.close);
    await cubit.load();

    expect(await cubit.remind(4), isFalse);
    expect(cubit.state.remindingUserIds, isEmpty);
    expect(cubit.state.wasReminded(_debt(), DateTime.now()), isFalse);
  });
}

PlayerDebt _debt({DateTime? remindedAt}) => PlayerDebt(
      user: UserDetails(
        id: 4,
        name: 'Ahmed',
        email: 'ahmed@example.com',
        isTeamOwner: false,
        roleId: 1,
        createdAt: _now,
        updatedAt: _now,
        teamDetails: null,
      ),
      fines: [
        FineDetails(
          id: 1,
          fineTypeDetails: FineTypeDetails(
            id: 1,
            title: 'For sent',
            defaultAmount: 25,
            createdAt: _now,
            updatedAt: _now,
          ),
          owedAmount: 25,
          hasBeenPaid: false,
          remindedAt: remindedAt,
          createdAt: _now,
          updatedAt: _now,
        ),
      ],
    );
