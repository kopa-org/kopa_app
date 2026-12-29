import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/fine_types_cubit.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/repository/fines_repository.dart';

final _now = DateTime(2026, 11, 29);

FineTypeDetails _type(int id, String title, int amount) => FineTypeDetails(
      id: id,
      title: title,
      defaultAmount: amount,
      createdAt: _now,
      updatedAt: _now,
    );

void main() {
  late List<FineTypeDetails> server;
  late List<(int, int)> saved;
  late List<(String, String)> created;
  late List<int> deleted;
  late List<FineTypesError> errors;
  Object? failure;
  Completer<void>? gate;

  setUp(() {
    server = [_type(1, 'For sent', 25), _type(2, 'Glemt udstyr', 50)];
    saved = [];
    created = [];
    deleted = [];
    errors = [];
    failure = null;
    gate = null;
  });

  Future<void> answer() async {
    await gate?.future;
    if (failure case final failure?) throw failure;
  }

  Future<FineTypesCubit> open() async {
    final cubit = FineTypesCubit(
      onFailure: errors.add,
      load: () async => [...server],
      saveAmount: (id, amount) async {
        saved.add((id, amount));
        await answer();
      },
      create: (title, amount) async {
        created.add((title, amount));
        await answer();
        server.add(_type(9, title, int.parse(amount)));
      },
      delete: (id) async {
        deleted.add(id);
        await answer();
        server.removeWhere((type) => type.id == id);
      },
      saveDelay: const Duration(milliseconds: 10),
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 40));
  int amountOf(FineTypesCubit cubit, int id) =>
      cubit.state.types.firstWhere((type) => type.id == id).defaultAmount;

  test('several taps save only the last price', () async {
    final cubit = await open();
    cubit
      ..setAmount(1, 30)
      ..setAmount(1, 35)
      ..setAmount(1, 40);
    expect(amountOf(cubit, 1), 40);
    expect(saved, isEmpty);
    await wait();
    expect(saved, [(1, 40)]);
  });

  test('a price put back to what it was is not sent', () async {
    final cubit = await open();
    cubit
      ..setAmount(1, 30)
      ..setAmount(1, 25);
    await wait();
    expect(saved, isEmpty);
  });

  test('a price changed while saving is sent after, never at the same time',
      () async {
    gate = Completer();
    final cubit = await open();
    cubit.setAmount(1, 30);
    await wait();
    cubit.setAmount(1, 45);
    await wait();
    expect(saved, [(1, 30)]);
    gate!.complete();
    await wait();
    expect(saved, [(1, 30), (1, 45)]);
    expect(amountOf(cubit, 1), 45);
  });

  test('a price that could not be saved goes back and says so', () async {
    failure = Exception('offline');
    final cubit = await open();
    cubit.setAmount(1, 30);
    await wait();
    expect(errors, [FineTypesError.price]);
    expect(amountOf(cubit, 1), 25);
  });

  test('leaving right after a change still saves it', () async {
    final cubit = await open();
    cubit.setAmount(2, 55);
    await cubit.close();
    expect(saved, [(2, 55)]);
  });

  test('adds a type once, and not one that is there already', () async {
    final cubit = await open();
    cubit.startAdding();
    expect(await cubit.add('  ', 25), isFalse);
    expect(await cubit.add('for SENT', 25), isFalse);
    expect(errors, [FineTypesError.exists]);

    gate = Completer();
    final first = cubit.add(' Selvmål ', 50);
    expect(await cubit.add('Selvmål', 50), isFalse);
    gate!.complete();
    expect(await first, isTrue);
    expect(created, [('Selvmål', '50')]);
    expect(cubit.state.adding, isFalse);
    expect(cubit.state.types.last.title, 'Selvmål');
  });

  test('a deleted type can be brought back', () async {
    final cubit = await open();
    final type = cubit.state.types.first;
    expect(await cubit.delete(type), isTrue);
    expect(deleted, [1]);
    expect(cubit.state.types.map((type) => type.id), [2]);
    expect(cubit.state.deleted, type);

    await cubit.undoDelete();
    expect(created, [('For sent', '25')]);
    expect(cubit.state.deleted, isNull);
    expect(cubit.state.types.map((type) => type.title), contains('For sent'));
  });

  test('a type in use stays and says why', () async {
    failure = FineTypeInUseException();
    final cubit = await open();
    expect(await cubit.delete(cubit.state.types.first), isFalse);
    expect(errors, [FineTypesError.inUse]);
    expect(cubit.state.types, hasLength(2));
    expect(cubit.state.deleted, isNull);
  });
}
