import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_actions_menu.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  for (final isTraining in [false, true]) {
    testWidgets(
        'menu without a result action offers deletion: training=$isTraining',
        (tester) async {
      var deletions = 0;
      await tester.pumpWidget(_app(MatchActionsMenu(
        isTraining: isTraining,
        onDelete: () => deletions++,
      )));
      await tester.tap(find.byKey(const ValueKey('match-actions-menu')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('match-register-result-action')),
          findsNothing);
      expect(
          find.byKey(const ValueKey('create-external-player')), findsNothing);
      expect(find.byKey(const ValueKey('edit-training-action')), findsNothing);
      expect(
          find.byKey(const ValueKey('match-edit-lineup-action')), findsNothing);
      expect(
          find.byKey(const ValueKey('match-visibility-action')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('delete-match-action')));
      await tester.pumpAndSettle();
      expect(deletions, 1);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (hasFinalScore, label) in [
    (false, 'Indtast kampresultat'),
    (true, 'Rediger kampresultat'),
  ]) {
    testWidgets('match menu offers the result: scored=$hasFinalScore',
        (tester) async {
      var results = 0;
      await tester.pumpWidget(_app(MatchActionsMenu(
        isTraining: false,
        hasFinalScore: hasFinalScore,
        onResult: () => results++,
        onDelete: () {},
      )));
      await tester.tap(find.byKey(const ValueKey('match-actions-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(results, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('every choice closes the menu and runs once', (tester) async {
    final chosen = <String>[];
    await tester.pumpWidget(_app(MatchActionsMenu(
      isTraining: false,
      onEdit: () => chosen.add('edit'),
      onEditLineup: () => chosen.add('lineup'),
      onToggleVisibility: () => chosen.add('visibility'),
      visibilityLabel: 'Skjul hold',
      onDelete: () => chosen.add('delete'),
    )));
    for (final key in [
      'edit-training-action',
      'match-edit-lineup-action',
      'match-visibility-action',
      'delete-match-action',
    ]) {
      await tester.tap(find.byKey(const ValueKey('match-actions-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Skjul hold'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
      expect(find.text('Skjul hold'), findsNothing);
    }
    expect(chosen, ['edit', 'lineup', 'visibility', 'delete']);
  });

  testWidgets('a tap outside closes the menu without doing anything',
      (tester) async {
    var deletions = 0;
    await tester.pumpWidget(_app(MatchActionsMenu(
      isTraining: false,
      onDelete: () => deletions++,
    )));
    await tester.tap(find.byKey(const ValueKey('match-actions-menu')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 500));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-match-action')), findsNothing);
    expect(deletions, 0);
  });
}

Widget _app(Widget menu) => MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(appBar: AppBar(actions: [menu])),
    );
