import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/state/app_data_changes.dart';

const _debounce = Duration(milliseconds: 30);

Future<void> _wait(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

void main() {
  late StreamController<AppDataChange> changes;

  setUp(() => changes = StreamController<AppDataChange>.broadcast());
  tearDown(() => changes.close());

  AppDataChangeSubscription subscribe(
    Set<AppDataChange> kinds,
    void Function() onChange,
  ) {
    return AppDataChangeSubscription(
      kinds: kinds,
      changes: changes.stream,
      onChange: onChange,
      debounce: _debounce,
    );
  }

  test('a burst of matching changes triggers one refresh', () async {
    var refreshes = 0;
    final subscription = subscribe(
      const {AppDataChange.results, AppDataChange.events},
      () => refreshes++,
    );

    // Saving a result with its goals publishes several changes at once.
    changes
      ..add(AppDataChange.results)
      ..add(AppDataChange.results)
      ..add(AppDataChange.events);
    await _wait(5);
    expect(refreshes, 0);

    await _wait(80);
    expect(refreshes, 1);
    await subscription.cancel();
  });

  test('ignores kinds the listener does not show', () async {
    var refreshes = 0;
    final subscription =
        subscribe(const {AppDataChange.results}, () => refreshes++);

    changes.add(AppDataChange.fines);
    await _wait(80);
    expect(refreshes, 0);
    await subscription.cancel();
  });

  test('a cancelled subscription drops a pending refresh', () async {
    var refreshes = 0;
    final subscription =
        subscribe(AppDataChange.values.toSet(), () => refreshes++);

    changes.add(AppDataChange.results);
    await _wait(1);
    await subscription.cancel();
    await _wait(80);
    expect(refreshes, 0);
  });

  test('published changes reach the shared stream', () async {
    final received = <AppDataChange>[];
    final subscription = AppDataChanges.stream.listen(received.add);

    AppDataChanges.notify(AppDataChange.results);
    await _wait(0);

    expect(received, [AppDataChange.results]);
    await subscription.cancel();
  });
}
