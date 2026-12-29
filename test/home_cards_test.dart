// The cards on Home on their own: the latest match and the countdown.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kopa/component/home/home_countdown.dart';
import 'package:kopa/component/home/home_statistics.dart';
import 'package:kopa/component/home/home_statistics_deck.dart';
import 'package:kopa/component/home/home_tasks_card.dart';
import 'package:kopa/component/home/latest_match_card.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/theme/app_theme.dart';

final _team = TeamDetails(
  id: 1,
  title: 'Kopa IF',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Future<void> _pump(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.lightTheme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ));

LatestMatchCard _latest({
  String home = 'Kopa IF',
  String away = 'Fremad',
  int homeScore = 2,
  int awayScore = 1,
  bool? isHomeTeam,
  MatchLogPlayer? own,
  double? points,
}) {
  final date = DateTime(2026, 11, 28, 14);
  return LatestMatchCard(
    match: MatchDetails(
      id: 1,
      homeTeam: home,
      awayTeam: away,
      homeTeamScore: homeScore,
      awayTeamScore: awayScore,
      isHomeTeam: isHomeTeam,
      date: date,
      location: '',
      createdAt: date,
      updatedAt: date,
    ),
    ownTeam: _team,
    ownNumbers: own,
    formPoints: points,
    onOpenMatch: () {},
    onOpenStatistics: () {},
    onOpenInForm: () {},
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('da'));

  group('latest match', () {
    testWidgets('leaves out what is not known', (tester) async {
      await _pump(tester, _latest());
      expect(find.text('Sejr'), findsOneWidget);
      expect(find.text('Personlig statistik'), findsNothing);
      expect(
          find.byKey(const ValueKey('home-player-of-the-match')), findsNothing);
      expect(find.byKey(const ValueKey('home-match-form')), findsNothing);
    });

    testWidgets('shows the own numbers and In form when there are any',
        (tester) async {
      await _pump(
        tester,
        _latest(
          own: const MatchLogPlayer(userId: 1, goals: 4, votes: 1),
          points: 18.5,
        ),
      );
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Stemme'), findsOneWidget);
      expect(find.text('+18,5'), findsOneWidget);
    });

    testWidgets('a home win against a fixture name variant is a win',
        (tester) async {
      await _pump(tester, _latest(home: 'Kopa IF (2)', homeScore: 3));
      expect(find.text('Sejr'), findsOneWidget);
    });

    testWidgets('an away loss is read from the away side', (tester) async {
      await _pump(tester, _latest(home: 'Fremad', away: 'Kopa IF'));
      expect(find.text('Tabt'), findsOneWidget);
    });

    testWidgets('falls back to the home flag when no name matches',
        (tester) async {
      await _pump(
          tester, _latest(home: 'Skjold', away: 'Vanløse', isHomeTeam: false));
      expect(find.text('Tabt'), findsOneWidget);
    });
  });

  testWidgets('the countdown reads aloud, and says when it has begun',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      HomeCountdown(
        target: DateTime.now()
            .add(const Duration(days: 4, hours: 3, minutes: 5, seconds: 30)),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    final l10n = await AppLocalizations.delegate.load(const Locale('da'));
    expect(find.bySemanticsLabel(l10n.homeCountdownLabel(4, 3, 5)),
        findsOneWidget);

    await _pump(
      tester,
      HomeCountdown(
          target: DateTime.now().subtract(const Duration(minutes: 1))),
    );
    expect(find.text(l10n.homeEventStarted), findsOneWidget);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the deck has no In form cards for a team without it',
      (tester) async {
    Future<void> deck(HomeStatistics statistics) => _pump(
          tester,
          HomeStatisticsDeck(
            key: UniqueKey(),
            statistics: statistics,
            onOpenStatistics: () {},
            onOpenInForm: () {},
          ),
        );
    await deck(const HomeStatistics());
    expect(find.text('I form'), findsNothing);
    await deck(const HomeStatistics(form: 104, formRank: TeamRank(4)));
    expect(find.text('I form'), findsOneWidget);
  });

  testWidgets('large text fits a small phone', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(
      tester,
      Column(children: [
        HomeCountdown(target: DateTime.now().add(const Duration(days: 12))),
        HomeTasksCard(tasks: [
          HomeTask(
            icon: KopaIcons.coin,
            title: 'Du skylder 1.250 kr.',
            detail: 'For sent til træning',
            action: 'Betal',
            onAction: () {},
          ),
        ]),
        _latest(
          away: 'Boldklubben Frem af 1886',
          own: const MatchLogPlayer(userId: 1, yellow: 1, red: 1),
          points: -118.5,
        ),
        HomeStatisticsDeck(
          statistics: const HomeStatistics(form: 104, formRank: TeamRank(4)),
          onOpenStatistics: () {},
          onOpenInForm: () {},
        ),
      ]),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
