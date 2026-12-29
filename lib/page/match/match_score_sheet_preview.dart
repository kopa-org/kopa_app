import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/page/match/after_match/after_match_cubit.dart';
import 'package:kopa/page/match/after_match/after_match_page.dart';
import 'package:kopa/theme/app_theme.dart';

@Preview(name: 'Enter match result', group: 'Matches', size: Size(390, 844))
Widget matchScoreSheetPreview() {
  final date = DateTime(2026, 12, 20, 11);
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    locale: const Locale('da'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: BlocProvider(
      create: (_) => AfterMatchCubit(
        match: MatchDetails(
          id: 1,
          homeTeam: 'Kopa FC',
          awayTeam: 'Frederiksberg BK',
          date: date,
          location: '',
          createdAt: date,
          updatedAt: date,
        ),
        user: null,
        homeScore: 2,
        awayScore: 1,
        saveScore: (home, away) async {},
      ),
      child: const AfterMatchPage(
        homeTeam: 'Kopa FC',
        awayTeam: 'Frederiksberg BK',
      ),
    ),
  );
}
