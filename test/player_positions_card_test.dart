import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/card/player_positions_card.dart';
import 'package:kopa/component/match/match_lineup_section.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/match/player_formation.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_theme.dart';

import 'support/match_setup.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    MatchSetup setup, {
    VoidCallback? onEdit,
    String language = 'da',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: MatchLineupSection(
            team: MatchTeam(
              match: setup.match,
              me: setup.me,
              squad: setup.squad,
            ),
            onEdit: onEdit,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final (language, message) in [
    ('en', 'Waiting for the team'),
    ('da', 'Venter på holdet'),
  ]) {
    testWidgets('$language: a hidden team has no line-up until it is shown',
        (tester) async {
      MatchSetup setup({required bool isVisible}) => MatchSetup(
            MatchSetup.leaderPicks,
            going: all(seven),
            slots: sevenSlots,
            isVisible: isVisible,
          );

      await pump(tester, setup(isVisible: false),
          onEdit: () {}, language: language);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(PitchPlayer), findsNothing);
      expect(find.text('Jonas'), findsNothing);
      expect(find.text('2-3-1'), findsNothing);
      expect(find.byKey(const ValueKey('match-lineup-create')), findsNothing);

      await pump(tester, setup(isVisible: true), language: language);
      expect(find.text(message), findsNothing);
      expect(find.text('Jonas'), findsOneWidget);
      expect(find.text('2-3-1'), findsOneWidget);
    });
  }

  testWidgets('saved places are kept, and the rest are empty', (tester) async {
    await pump(
      tester,
      MatchSetup(
        MatchSetup.firstCome,
        going: all([bo, jonas, mads]),
        slots: {jonas: 0, bo: 3},
      ),
    );
    expect(find.byType(PitchPlayer), findsNWidgets(7));
    // The goalkeeper stands at the bottom.
    expect(
      tester.getCenter(find.text('Bo')).dy,
      lessThan(tester.getCenter(find.text('Jonas')).dy - 80),
    );
    // Somebody who only signed up is on the bench, not in the line-up.
    expect(find.text('På bænken: Mads'), findsOneWidget);
  });

  testWidgets('without a line-up anybody can start one', (tester) async {
    var edits = 0;
    await pump(
      tester,
      MatchSetup(MatchSetup.firstCome, going: all(seven)),
      onEdit: () => edits++,
    );
    expect(find.text('Ingen opstilling endnu'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('match-lineup-create')));
    expect(edits, 1);
  });

  for (final (label, count) in [
    ('2-3-1', 7),
    ('3-1-2', 7),
    ('4-2-3-1', 11),
    ('3-5-2', 11),
  ]) {
    test('$label keeps everybody on the pitch and apart', () {
      final slots = PlayerFormation.fromString(label, playerCount: count).slots;
      expect(slots, hasLength(count));
      expect(slots.first.role, FormationRole.goalkeeper);
      for (final slot in slots) {
        expect(slot.x, inInclusiveRange(.1, .9));
        expect(slot.y, inInclusiveRange(.1, .9));
        // The own goal is at the bottom.
        expect(slot.y, lessThanOrEqualTo(slots.first.y));
      }
      for (final (index, a) in slots.indexed) {
        for (final b in slots.skip(index + 1)) {
          expect((a.x - b.x).abs() > .15 || (a.y - b.y).abs() > .12, isTrue);
        }
      }
    });
  }
}
