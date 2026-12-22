import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/helpers/sms_composer.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/page/match/add_external_player_dialog.dart';

void main() {
  testWidgets('a new loan player returns the trimmed name and phone',
      (tester) async {
    final result = await _open(tester);
    expect(find.text('Tilføj lånespiller'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('external-player-name-field')),
      '  Guest Player  ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('external-player-phone-field')),
      '12 34 56 78',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('external-player-add')));
    await tester.pumpAndSettle();

    expect(result.value?.name, 'Guest Player');
    expect(result.value?.phone, '12 34 56 78');
  });

  testWidgets('the phone number is optional', (tester) async {
    final result = await _open(tester);
    await tester.enterText(
      find.byKey(const ValueKey('external-player-name-field')),
      'Guest',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('external-player-add')));
    await tester.pumpAndSettle();
    expect(result.value?.name, 'Guest');
    expect(result.value?.phone, isNull);
  });

  testWidgets('a wrong phone number is corrected in the sheet', (tester) async {
    final result = await _open(tester);
    final phone = find.byKey(const ValueKey('external-player-phone-field'));
    await tester.enterText(
      find.byKey(const ValueKey('external-player-name-field')),
      'Guest',
    );
    await tester.enterText(phone, '45+12');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('external-player-add')));
    await tester.pumpAndSettle();
    expect(result.value, isNull);
    expect(find.textContaining('Tjek nummeret'), findsOneWidget);
    expect(find.text('Guest'), findsOneWidget);

    await tester.enterText(phone, '(+45) 12-34-56-78');
    await tester.pump();
    expect(find.textContaining('Tjek nummeret'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('external-player-add')));
    await tester.pumpAndSettle();
    expect(result.value?.phone, '(+45) 12-34-56-78');
  });

  testWidgets('a saved player is one tap, unless already in the match',
      (tester) async {
    final result = await _open(tester, saved: _saved, added: {1});
    await tester.tap(find.byKey(const ValueKey('saved-external-player-1')));
    await tester.pumpAndSettle();
    expect(result.value, isNull);
    expect(find.text('Er med i kampen'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('saved-external-player-2')));
    await tester.pumpAndSettle();
    expect(result.value?.name, 'Oliver');
    expect(result.value?.phone, '87654321');
  });

  testWidgets('a saved player can be removed from the list', (tester) async {
    final deleted = <int>[];
    await _open(tester, saved: _saved, onDelete: deleted.add);
    await tester
        .tap(find.byKey(const ValueKey('saved-external-player-remove-2')));
    await tester.pumpAndSettle();
    expect(deleted, isEmpty);
    await tester.tap(find.text('Fjern fra listen'));
    await tester.pumpAndSettle();
    expect(deleted, [2]);
    expect(find.text('Oliver'), findsNothing);
    expect(find.text('Kasper'), findsOneWidget);
  });

  test('the sms link fits each platform and keeps the text intact', () {
    for (final (platform, separator) in [
      (TargetPlatform.iOS, '&'),
      (TargetPlatform.android, '?'),
    ]) {
      expect(
        smsComposerUri(
          phone: '+45 12 34 56 78',
          body: 'Hej & på gensyn',
          platform: platform,
        ).toString(),
        'sms:+4512345678${separator}body=Hej%20%26%20p%C3%A5%20gensyn',
      );
    }
  });
}

const _saved = [
  SavedExternalPlayer(id: 1, name: 'Kasper'),
  SavedExternalPlayer(id: 2, name: 'Oliver', phone: '87654321'),
];

Future<ValueNotifier<ExternalPlayerDraft?>> _open(
  WidgetTester tester, {
  List<SavedExternalPlayer> saved = const [],
  Set<int> added = const {},
  void Function(int id)? onDelete,
}) async {
  final result = ValueNotifier<ExternalPlayerDraft?>(null);
  addTearDown(result.dispose);
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            result.value = await showAddExternalPlayerDialog(
              context,
              addedSavedPlayerIds: added,
              loadSavedPlayers: () async => saved,
              deleteSavedPlayer: (id) async => onDelete?.call(id),
            );
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
  return result;
}
