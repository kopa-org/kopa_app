import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kopa/component/card/all_games_card.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('da_DK');
  });

  final inThreeDays = DateTime.now().add(const Duration(days: 3));

  testWidgets('sorts matches ascending and makes every entry actionable',
      (tester) async {
    final upcoming = _match(
      id: 1,
      date: DateTime(inThreeDays.year, inThreeDays.month, inThreeDays.day, 20),
      meetingTime: DateTime(
          inThreeDays.year, inThreeDays.month, inThreeDays.day, 19, 15),
      homeTeam: 'Kopa IF',
      awayTeam: 'Fremad',
      isCurrentUserRegistered: true,
    );
    final completed = _match(
      id: 2,
      date: DateTime(2026, 5, 2, 13),
      homeTeam: 'Kopa IF',
      awayTeam: 'Boldklubben',
      homeScore: 3,
      awayScore: 1,
    );
    final earliest = _match(
      id: 3,
      date: DateTime(2026, 1, 9, 11),
      homeTeam: 'Østerbro',
      awayTeam: 'Kopa IF',
      homeScore: 0,
      awayScore: 2,
    );
    MatchDetails? tapped;
    await _pump(tester, [completed, upcoming, earliest],
        ownTeamName: 'Profile team name',
        onMatchTap: (match) => tapped = match);

    expect(find.text('Tilmeldt'), findsOneWidget);
    expect(find.text('20:00'), findsOneWidget);
    expect(find.text('mød 19:15'), findsOneWidget);
    expect(find.text('Sejr'), findsNWidgets(2));
    expect(find.text('Fre. 9. jan.'), findsOneWidget);
    double top(int id) =>
        tester.getTopLeft(find.byKey(ValueKey('match-entry-$id'))).dy;
    expect(top(3), lessThan(top(2)));
    expect(top(2), lessThan(top(1)));

    for (final id in [1, 2, 3]) {
      await tester.tap(find.byKey(ValueKey('match-entry-$id')));
      expect(tapped?.id, id);
    }
  });

  testWidgets('the winner stands out, and the own team before kick-off',
      (tester) async {
    FontWeight? weight(String text) =>
        tester.widget<Text>(find.text(text)).style?.fontWeight;

    await _pump(tester, [
      _match(
        id: 1,
        date: DateTime(2026, 5, 2),
        homeTeam: 'Kopa IF',
        awayTeam: 'Fremad',
        homeScore: 0,
        awayScore: 4,
      ),
    ]);
    expect(find.text('Tabt'), findsOneWidget);
    expect(weight('Fremad'), FontWeight.w700);
    expect(weight('Kopa IF'), FontWeight.w500);
    expect(weight('4'), FontWeight.w800);
    expect(weight('0'), FontWeight.w500);

    await _pump(tester, [
      _match(id: 2, date: inThreeDays, homeTeam: 'Kopa IF', awayTeam: 'Fremad'),
    ]);
    expect(weight('Kopa IF'), FontWeight.w700);
    expect(weight('Fremad'), FontWeight.w500);
  });

  testWidgets('each result has its own colour', (tester) async {
    MatchDetails result(int id, int own, int other) => _match(
          id: id,
          date: DateTime(2026, 5, id),
          homeTeam: 'Kopa IF',
          awayTeam: 'Fremad',
          homeScore: own,
          awayScore: other,
        );
    await _pump(tester, [result(1, 0, 1), result(2, 1, 1), result(3, 2, 1)]);

    const colors = AppColors.light;
    for (final (label, color) in [
      ('Tabt', colors.errorForeground),
      ('Uafgjort', colors.textSecondary),
      ('Sejr', colors.successForeground),
    ]) {
      expect(tester.widget<Text>(find.text(label)).style?.color, color);
    }
    // Answers no longer matter once there is a result.
    expect(find.text('Kommer du?'), findsNothing);
  });

  testWidgets('asks who has not answered, and lets a no be changed',
      (tester) async {
    final asked = <int>[];
    MatchDetails? opened;
    await _pump(
      tester,
      [
        _match(id: 1, date: inThreeDays, homeTeam: 'Kopa IF', awayTeam: 'A'),
        _match(
          id: 2,
          date: inThreeDays.add(const Duration(days: 1)),
          homeTeam: 'Kopa IF',
          awayTeam: 'B',
          isCurrentUserAttending: false,
        ),
      ],
      onMatchTap: (match) => opened = match,
      onAnswer: (match) => asked.add(match.id),
    );

    final question = find.byKey(const ValueKey('match-answer-1'));
    expect(tester.getSize(question).height, greaterThanOrEqualTo(48));
    await tester.tap(question);
    expect(tester.widget<Text>(find.text('Afbud')).style?.color,
        AppColors.light.errorForeground);
    await tester.tap(find.byKey(const ValueKey('match-answer-2')));
    expect(asked, [1, 2]);
    expect(opened, isNull);
  });

  testWidgets('a past season asks nobody', (tester) async {
    await _pump(tester, [
      _match(id: 1, date: inThreeDays, homeTeam: 'Kopa IF', awayTeam: 'A'),
    ]);
    expect(find.text('Kommer du?'), findsNothing);
  });

  testWidgets('a missing result is entered from the list, the rest opens',
      (tester) async {
    MatchDetails? resultMatch;
    MatchDetails? openedMatch;
    await _pump(
      tester,
      [
        _match(
          id: 9,
          date: DateTime.now().subtract(const Duration(hours: 2)),
          homeTeam: 'Kopa IF',
          awayTeam: 'Fremad',
        ),
      ],
      onMatchTap: (match) => openedMatch = match,
      onEnterResult: (match) => resultMatch = match,
      onAnswer: (_) {},
    );

    expect(find.text('Kommer du?'), findsNothing);
    await tester.tap(find.text('Resultat'));
    expect(resultMatch?.id, 9);
    expect(openedMatch, isNull);

    await tester.tap(find.text('Fremad'), warnIfMissed: false);
    expect(openedMatch?.id, 9);
  });

  testWidgets('today is marked before the first event from today on',
      (tester) async {
    final matches = [
      _match(
        id: 1,
        date: DateTime.now().subtract(const Duration(days: 3)),
        homeTeam: 'Kopa IF',
        awayTeam: 'A',
        homeScore: 1,
        awayScore: 0,
      ),
      _match(id: 2, date: inThreeDays, homeTeam: 'Kopa IF', awayTeam: 'B'),
    ];
    final today = find.byKey(const ValueKey('match-list-today'));

    await _pump(tester, matches, showToday: true);
    expect(tester.widget<Text>(today).data, startsWith('I dag, '));
    final y = tester.getTopLeft(today).dy;
    expect(
        y,
        greaterThan(
            tester.getTopLeft(find.byKey(const ValueKey('match-entry-1'))).dy));
    expect(
        y,
        lessThan(
            tester.getTopLeft(find.byKey(const ValueKey('match-entry-2'))).dy));

    await _pump(tester, matches);
    expect(today, findsNothing);
    await _pump(tester, matches.take(1).toList(), showToday: true);
    expect(today, findsNothing);
  });

  testWidgets('says today and tomorrow in front of the date', (tester) async {
    final now = DateTime.now();
    DateTime noon(int days) =>
        DateTime(now.year, now.month, now.day + days, 12);
    await _pump(tester, [
      for (final days in [0, 1, 2])
        _match(
            id: days + 1,
            date: noon(days),
            homeTeam: 'Kopa IF',
            awayTeam: 'A',
            homeScore: 1,
            awayScore: 1),
    ]);
    expect(find.textContaining('I dag, '), findsOneWidget);
    expect(find.textContaining('I morgen, '), findsOneWidget);
  });

  testWidgets('renders training without opponent or result controls',
      (tester) async {
    final date =
        DateTime(inThreeDays.year, inThreeDays.month, inThreeDays.day, 18);
    await _pump(
        tester,
        [
          MatchDetails(
            id: 20,
            type: MatchDetails.trainingType,
            date: date,
            location: 'Træningsbanen',
            category: 'Pasninger',
            createdAt: date,
            updatedAt: date,
            isCurrentUserRegistered: true,
          ),
          MatchDetails(
            id: 21,
            type: MatchDetails.trainingType,
            date: DateTime.now().subtract(const Duration(days: 2)),
            location: '',
            createdAt: date,
            updatedAt: date,
          ),
        ],
        onEnterResult: (_) {});

    expect(find.text('Træning'), findsNWidgets(2));
    expect(find.text('Pasninger · Træningsbanen'), findsOneWidget);
    expect(find.text('18:00'), findsOneWidget);
    expect(find.text('Tilmeldt'), findsOneWidget);
    expect(find.text('Resultat'), findsNothing);
    expect(find.byKey(const ValueKey('training-entry-20')), findsOneWidget);
  });

  testWidgets('large text fits a small phone', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(
      tester,
      [
        _match(
          id: 1,
          date: inThreeDays,
          meetingTime: inThreeDays,
          homeTeam: 'Boldklubben Frem af 1886',
          awayTeam: 'Kopa IF',
        ),
        _match(
          id: 2,
          date: DateTime.now().subtract(const Duration(days: 1)),
          homeTeam: 'Boldklubben Frem af 1886',
          awayTeam: 'Kopa IF',
        ),
      ],
      onAnswer: (_) {},
      onEnterResult: (_) {},
    );
    expect(tester.takeException(), isNull);
  });

  test('results are counted from the own team\'s side', () {
    expect(
      ownTeamResults([
        _match(
            id: 1,
            date: DateTime(2026, 5, 1),
            homeTeam: 'Fremad',
            awayTeam: 'Kopa IF',
            homeScore: 0,
            awayScore: 2),
        _match(
            id: 2,
            date: DateTime(2026, 5, 2),
            homeTeam: 'Kopa IF',
            awayTeam: 'Skjold',
            homeScore: 0,
            awayScore: 2),
        _match(
            id: 3,
            date: DateTime(2026, 5, 3),
            homeTeam: 'Kopa IF',
            awayTeam: 'Vanløse'),
      ], 'Kopa IF'),
      [MatchResultStatus.win, MatchResultStatus.loss],
    );
  });

  for (final (mode, selected, visible, past, plays, label) in [
    ('squad_selection', null, false, false, true, 'Til rådighed'),
    ('squad_selection', false, false, false, true, 'Til rådighed'),
    ('squad_selection', false, true, false, true, 'Ikke udtaget'),
    ('squad_selection', true, false, false, true, 'Udtaget'),
    ('squad_selection', null, false, true, true, null),
    ('squad_selection', null, false, false, false, null),
    ('team_leader_selection', null, false, false, true, null),
  ]) {
    testWidgets(
        'status is as on the match page: $mode $selected $visible $past $plays',
        (tester) async {
      final date = DateTime.now().add(Duration(days: past ? -3 : 3));
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('da'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: AllGamesCard(
            matches: [
              MatchDetails(
                id: 30,
                homeTeam: 'Kopa',
                awayTeam: 'B.93',
                date: date,
                location: 'Kopa Stadion',
                createdAt: date,
                updatedAt: date,
                rsvpSelectionMode: mode,
                lineupVisible: visible,
                isCurrentUserSelected: selected,
              ),
            ],
            currentUserId: 1,
            currentUserPlaysMatches: plays,
            onMatchTap: (_) {},
          ),
        ),
      ));
      for (final text in ['Til rådighed', 'Udtaget', 'Ikke udtaget']) {
        expect(find.text(text), text == label ? findsOneWidget : findsNothing);
      }
    });
  }
}

Future<void> _pump(
  WidgetTester tester,
  List<MatchDetails> matches, {
  String? ownTeamName = 'Kopa IF',
  ValueChanged<MatchDetails>? onMatchTap,
  ValueChanged<MatchDetails>? onAnswer,
  ValueChanged<MatchDetails>? onEnterResult,
  bool showToday = false,
}) =>
    tester.pumpWidget(MaterialApp(
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AllGamesCard(
            matches: matches,
            ownTeamName: ownTeamName,
            currentUserId: 7,
            onMatchTap: onMatchTap ?? (_) {},
            onAnswer: onAnswer,
            onEnterResult: onEnterResult,
            showToday: showToday,
          ),
        ),
      ),
    ));

MatchDetails _match({
  required int id,
  required DateTime date,
  required String homeTeam,
  required String awayTeam,
  int? homeScore,
  int? awayScore,
  bool isHomeTeam = true,
  bool isCurrentUserRegistered = false,
  bool? isCurrentUserAttending,
  DateTime? meetingTime,
  List<EventAttendanceDetails> attendanceDetailsList = const [],
}) {
  return MatchDetails(
    id: id,
    homeTeam: homeTeam,
    awayTeam: awayTeam,
    date: date,
    location: 'Kopa Stadion',
    createdAt: date,
    updatedAt: date,
    homeTeamScore: homeScore,
    awayTeamScore: awayScore,
    isHomeTeam: isHomeTeam,
    isCurrentUserRegistered: isCurrentUserRegistered,
    isCurrentUserAttending: isCurrentUserAttending,
    meetingTime: meetingTime,
    attendanceDetailsList: attendanceDetailsList,
  );
}
