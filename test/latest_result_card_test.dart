import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/home/latest_result_card.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

void main() {
  testWidgets('does not show match events on the latest result card',
      (tester) async {
    final matchDate = DateTime(2026, 8, 17, 20);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: <ThemeExtension<dynamic>>[
            AppColors.light,
            AppTextStyles.light,
          ],
        ),
        locale: const Locale('da'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeLatestResultCard(
              match: MatchDetails(
                id: 1,
                homeTeam: 'Kopa IF',
                awayTeam: 'Fremad',
                date: matchDate,
                location: 'Kopa Stadion',
                createdAt: matchDate,
                updatedAt: matchDate,
                homeTeamScore: 2,
                awayTeamScore: 1,
                matchEventDetailsList: [
                  MatchEventDetails(
                    id: 1,
                    eventId: 1,
                    type: MatchEventType.goal,
                    minute: 42,
                    teamId: 1,
                    goalscorerUserId: 1,
                    goalscorerUserName: 'Test User',
                  ),
                ],
              ),
              currentUser: _user(),
              onOpenMatch: (_) {},
              matchHeroTag: (_, source) => source,
            ),
          ),
        ),
      ),
    );

    expect(find.text('2 - 1'), findsOneWidget);
    expect(find.text('Kamphistorik'), findsOneWidget);
    expect(find.text('Mål'), findsOneWidget);
    expect(find.text('Gule kort'), findsOneWidget);
    expect(find.text('Røde kort'), findsOneWidget);
    expect(find.textContaining('Vis alle hændelser'), findsNothing);
    expect(find.text('Test User'), findsNothing);
  });

  group('result badge', () {
    Future<MatchResultStatus> resultFor(
      WidgetTester tester, {
      required String homeTeam,
      required String awayTeam,
      required int homeScore,
      required int awayScore,
      bool? isHomeTeam,
    }) async {
      final date = DateTime(2026, 11, 28, 14);
      await tester.pumpWidget(_wrap(HomeLatestResultCard(
        match: MatchDetails(
          id: 2,
          homeTeam: homeTeam,
          awayTeam: awayTeam,
          date: date,
          location: 'Kopa Stadion',
          createdAt: date,
          updatedAt: date,
          homeTeamScore: homeScore,
          awayTeamScore: awayScore,
          isHomeTeam: isHomeTeam,
        ),
        currentUser: _user(teamTitle: 'Kopa IF'),
        onOpenMatch: (_) {},
        matchHeroTag: (_, source) => source,
      )));
      return tester
          .widget<MatchResultBadge>(find.byType(MatchResultBadge))
          .result;
    }

    testWidgets('a home win against a fixture name variant is a win',
        (tester) async {
      // The DBU fixture names the team "Kopa IF (1)"; the team is "Kopa IF".
      final result = await resultFor(
        tester,
        homeTeam: 'Kopa IF (1)',
        awayTeam: 'Fremad',
        homeScore: 9,
        awayScore: 2,
        isHomeTeam: true,
      );
      expect(result, MatchResultStatus.win);
    });

    testWidgets('an away loss is read from the away side', (tester) async {
      final result = await resultFor(
        tester,
        homeTeam: 'Fremad',
        awayTeam: 'kopa-if',
        homeScore: 9,
        awayScore: 2,
        isHomeTeam: true,
      );
      expect(result, MatchResultStatus.loss);
    });

    testWidgets('falls back to the home flag when no name matches',
        (tester) async {
      final home = await resultFor(
        tester,
        homeTeam: 'Hold 1',
        awayTeam: 'Fremad',
        homeScore: 9,
        awayScore: 2,
        isHomeTeam: true,
      );
      expect(home, MatchResultStatus.win);

      final away = await resultFor(
        tester,
        homeTeam: 'Fremad',
        awayTeam: 'Hold 1',
        homeScore: 2,
        awayScore: 9,
        isHomeTeam: false,
      );
      expect(away, MatchResultStatus.win);
    });
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: ThemeData(
      extensions: <ThemeExtension<dynamic>>[
        AppColors.light,
        AppTextStyles.light,
      ],
    ),
    locale: const Locale('da'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

UserDetails _user({String? teamTitle}) {
  final now = DateTime(2026, 1, 1);
  return UserDetails(
    id: 1,
    name: 'Test User',
    email: 'test@example.com',
    isTeamOwner: false,
    roleId: 1,
    createdAt: now,
    updatedAt: now,
    teamDetails: teamTitle == null
        ? null
        : TeamDetails(
            id: 1,
            title: teamTitle,
            createdAt: now,
            updatedAt: now,
          ),
  );
}
