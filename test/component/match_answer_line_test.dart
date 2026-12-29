import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_answer_line.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/helpers/match_place.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  final da = lookupAppLocalizations(const Locale('da'));
  late List<String> answers;

  Future<void> pump(
    WidgetTester tester,
    MatchRsvpStatus status, {
    bool coachPicks = false,
    bool isFull = false,
    int? queuePosition,
    bool canAnswer = true,
    bool isSaving = false,
  }) async {
    answers = [];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MatchAnswerLine(
          status: status,
          coachPicks: coachPicks,
          isFull: isFull,
          queuePosition: queuePosition,
          canAnswer: canAnswer,
          isSaving: isSaving,
          going: const [(name: 'Ada Bo', position: 'striker')],
          onAccept: () => answers.add('yes'),
          onDecline: () => answers.add('no'),
        ),
      ),
    ));
    // The spinner never settles.
    isSaving ? await tester.pump() : await tester.pumpAndSettle();
  }

  testWidgets('an open match asks, and both answers go through',
      (tester) async {
    await pump(tester, MatchRsvpStatus.pending);
    await tester.tap(find.text(da.matchAnswerComing));
    await tester.tap(find.text(da.homeAttendanceNo));
    expect(answers, ['yes', 'no']);
  });

  for (final status in MatchRsvpStatus.values) {
    testWidgets('saving takes no other answer: $status', (tester) async {
      await pump(tester, status, isSaving: true);
      for (final pill in find.byType(InkWell).evaluate().toList()) {
        await tester.tap(find.byWidget(pill.widget), warnIfMissed: false);
        await tester.pump();
      }
      expect(answers, isEmpty);
    });
  }

  testWidgets('the wording follows the setup', (tester) async {
    await pump(tester, MatchRsvpStatus.pending, coachPicks: true);
    expect(find.text(da.matchAnswerCanPlay), findsOneWidget);
    await pump(tester, MatchRsvpStatus.pending, isFull: true);
    expect(find.text(da.matchAnswerWaitlist), findsOneWidget);
    await pump(tester, MatchRsvpStatus.available, coachPicks: true);
    expect(find.text(da.matchSquadAvailableStatus), findsOneWidget);
    await pump(tester, MatchRsvpStatus.attending, coachPicks: true);
    expect(find.text(da.matchRsvpYouAreSelected), findsOneWidget);
    await pump(tester, MatchRsvpStatus.notSelected, coachPicks: true);
    expect(find.text(da.matchAnswerNotSelected), findsOneWidget);
  });

  testWidgets('a plain yes and no switch with one tap', (tester) async {
    await pump(tester, MatchRsvpStatus.attending);
    await tester.tap(find.text(da.matchAnswerIn));
    expect(answers, ['no']);
    await pump(tester, MatchRsvpStatus.declined);
    await tester.tap(find.text(da.matchAnswerOut));
    expect(answers, ['yes']);
  });

  testWidgets('a yes is a green thumb up, a no a red one pointing down',
      (tester) async {
    Future<(String, ColorFilter?)> thumb(MatchRsvpStatus status) async {
      await pump(tester, status);
      final picture = tester
          .widget<SvgPicture>(find.byKey(const ValueKey('match-answer-thumb')));
      return (
        (picture.bytesLoader as SvgAssetLoader).assetName,
        picture.colorFilter,
      );
    }

    const up = 'assets/icons/match/rsvp_thumb.svg';
    const down = 'assets/icons/match/rsvp_thumb_down.svg';
    ColorFilter tint(Color color) => ColorFilter.mode(color, BlendMode.srcIn);
    expect(await thumb(MatchRsvpStatus.attending),
        (up, tint(AppColors.light.grass)));
    expect(await thumb(MatchRsvpStatus.available),
        (up, tint(AppColors.light.grass)));
    expect(await thumb(MatchRsvpStatus.declined),
        (down, tint(AppColors.light.cardRed)));
  });

  testWidgets('giving up a place that can be lost asks first', (tester) async {
    await pump(tester, MatchRsvpStatus.attending, queuePosition: 2);
    await tester.tap(find.text(da.matchAnswerWaitlist));
    await tester.pumpAndSettle();
    expect(find.text(da.matchAnswerLeaveTitle), findsOneWidget);
    await tester.tap(find.text(da.onboardingCancel));
    await tester.pumpAndSettle();
    expect(answers, isEmpty);

    await tester.tap(find.text(da.matchAnswerWaitlist));
    await tester.pumpAndSettle();
    await tester.tap(find.text(da.matchSquadWithdraw));
    await tester.pumpAndSettle();
    expect(answers, ['no']);
  });

  testWidgets('a leader who does not play is not asked', (tester) async {
    await pump(tester, MatchRsvpStatus.pending, canAnswer: false);
    expect(find.text(da.matchAnswerComing), findsNothing);
  });

  test('a location splits into ground and pitch', () {
    (String, String?) split(String location) {
      final place = MatchPlace.of(location);
      return (place.ground, place.pitch);
    }

    expect(split('Fælledparken, bane 3'), ('Fælledparken', 'Bane 3'));
    expect(
        split('Kløvermarken, Kunstbane 12'), ('Kløvermarken', 'Kunstbane 12'));
    expect(split('Fælledparken'), ('Fælledparken', null));
    expect(split('Banevej 4, 2300 København S'), ('Banevej 4', null));
    expect(split(''), ('', null));
  });
}
