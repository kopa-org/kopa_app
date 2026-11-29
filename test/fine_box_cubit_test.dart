import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/fine_box_cubit.dart';
import 'package:kopa/model/fine_box_details.dart';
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
}
