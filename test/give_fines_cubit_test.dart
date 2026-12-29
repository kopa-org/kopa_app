import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/give_fines_cubit.dart';
import 'package:kopa/model/create_user_fine_command.dart';
import 'package:kopa/model/fine_type_details.dart';
import 'package:kopa/model/user_details.dart';

final _now = DateTime(2026, 11, 29);

FineTypeDetails _type(int id, String title, int amount) => FineTypeDetails(
      id: id,
      title: title,
      defaultAmount: amount,
      createdAt: _now,
      updatedAt: _now,
    );

UserDetails _player(int id, String name, String position) => UserDetails(
      id: id,
      name: name,
      email: '$id@example.com',
      isTeamOwner: false,
      roleId: 1,
      position: position,
      createdAt: _now,
      updatedAt: _now,
      teamDetails: null,
    );

void main() {
  /// Every request, as (fine type, players, price each).
  late List<(String, String, String)> sent;
  late List<CreateUserFineCommand> commands;
  late List<int> deleted;
  late Set<String> failingTypes;
  late Set<int> failingDeletes;
  Completer<void>? gate;
  var nextId = 0;

  setUp(() {
    sent = [];
    commands = [];
    deleted = [];
    failingTypes = {};
    failingDeletes = {};
    gate = null;
    nextId = 100;
  });

  Future<GiveFinesCubit> open() async {
    final cubit = GiveFinesCubit(
      loadTypes: () async => [
        _type(1, 'For sent', 25),
        _type(2, 'Glemt udstyr', 50),
        _type(3, 'Rødt kort', 100),
      ],
      loadSquad: () async => [
        _player(11, 'Anna', 'striker'),
        _player(12, 'Bo', 'goalkeeper'),
        _player(13, 'Carl', 'midfield'),
      ],
      loadMatches: () async => const [],
      give: (fines) async {
        commands.addAll(fines);
        sent.add((
          fines.first.fineTypeId,
          [for (final fine in fines) fine.userId].join(' '),
          fines.first.owedAmount,
        ));
        await gate?.future;
        if (failingTypes.contains(fines.first.fineTypeId)) {
          throw Exception('offline');
        }
        return [for (final _ in fines) nextId++];
      },
      delete: (id) async {
        if (failingDeletes.contains(id)) throw Exception('offline');
        deleted.add(id);
      },
    );
    addTearDown(cubit.close);
    await cubit.load();
    return cubit;
  }

  Future<GiveFinesCubit> openWithThree() async => await open()
    ..togglePlayer(3, 11)
    ..togglePlayer(2, 13)
    ..togglePlayer(2, 12);

  test('the squad is listed from the back, and picking adds up', () async {
    final cubit = await openWithThree();
    expect(
        cubit.state.squad.map((player) => player.name), ['Bo', 'Carl', 'Anna']);
    expect(cubit.state.count, 3);
    expect(cubit.state.total, 200);

    cubit.togglePlayer(2, 13);
    expect(cubit.state.count, 2);
    expect(cubit.state.total, 150);
  });

  test('sends one request per type of fine, also when tapped twice', () async {
    gate = Completer();
    final cubit = await openWithThree();
    cubit.setNote(2, ' Glemte støvler ');
    final first = cubit.give();
    expect(await cubit.give(), isEmpty);
    // Too late to change what is on its way.
    cubit.togglePlayer(3, 12);
    gate!.complete();
    expect(await first, isEmpty);

    expect(sent, [
      ('2', '13 12', '50'),
      ('3', '11', '100'),
    ]);
    expect(commands.map((fine) => fine.note),
        ['Glemte støvler', 'Glemte støvler', null]);
    expect(cubit.state.done, isTrue);
    expect(cubit.state.givenCount, 3);
    expect(cubit.state.givenTotal, 200);
    expect(cubit.state.count, 0);
    expect(await cubit.give(), isEmpty);
    expect(sent, hasLength(2));
  });

  test('trying again sends only the fines that failed', () async {
    failingTypes = {'3'};
    final cubit = await openWithThree();
    expect(await cubit.give(), ['Rødt kort']);
    expect(cubit.state.done, isFalse);
    expect(cubit.state.givenCount, 2);
    expect(cubit.state.count, 1);
    expect(cubit.state.openId, 3);

    failingTypes = {};
    expect(await cubit.give(), isEmpty);
    expect(sent.map((request) => request.$1), ['2', '3', '3']);
    expect(cubit.state.done, isTrue);
    expect(cubit.state.givenCount, 3);
  });

  test('undo deletes everything given and keeps the choices', () async {
    final cubit = await openWithThree();
    await cubit.give();
    expect(await cubit.undo(), isTrue);
    expect(deleted, [100, 101, 102]);
    expect(cubit.state.done, isFalse);
    expect(cubit.state.given, isEmpty);
    expect(cubit.state.count, 3);
    expect(cubit.state.total, 200);
  });

  test('a fine that could not be undone stays on the list', () async {
    failingDeletes = {101};
    final cubit = await openWithThree();
    await cubit.give();
    expect(await cubit.undo(), isFalse);
    expect(deleted, [100, 102]);
    expect(cubit.state.done, isTrue);
    expect(cubit.state.givenCount, 1);
    expect(cubit.state.given.single.players.single.name, 'Bo');

    failingDeletes = {};
    expect(await cubit.undo(), isTrue);
    expect(deleted, [100, 102, 101]);
    expect(cubit.state.count, 3);
  });
}
