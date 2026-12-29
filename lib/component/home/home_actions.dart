import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/home_cubit.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/page/profile/profile_settings_page.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

/// Where the parts of Home lead to.

Future<void> openHomeMatch(
  BuildContext context,
  MatchDetails match,
  String source,
) async {
  AppAnalytics.logEvent('match_opened', parameters: {'source': source});
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => MatchDetailsPage(
        matchId: match.id,
        initialMatch: match,
        showBottomNavigationBar: false,
        badgesFlyFromHome: true,
      ),
    ),
  );
  if (context.mounted) await refreshHome(context);
}

/// Fetches everything again without taking the page away meanwhile.
Future<void> refreshHome(BuildContext context) async {
  final teamId = context.read<AuthCubit>().state.user?.teamDetails?.id;
  if (teamId == null) return;
  await context
      .read<HomeCubit>()
      .fetchDashboardData(teamId, showLoading: false, forceRefresh: true);
}

Future<void> enterHomeMatchResult(BuildContext context, MatchDetails match) =>
    showMatchScoreSheet(
      context: context,
      match: match,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      homeScore: match.homeTeamScore,
      awayScore: match.awayTeamScore,
      onSave: (home, away) =>
          MatchRepository.updateMatchScore(match.id, home, away),
    ).then((score) {
      // Saving publishes the result; home and statistics refresh.
      if (score != null) AppAnalytics.logEvent('match_score_updated');
    });

void openHomeFineBox(BuildContext context) {
  AppAnalytics.logEvent('fine_box_opened');
  context.go(AppRouter.fineBox);
}

void openHomeStatistics(BuildContext context) {
  AppAnalytics.logEvent('statistics_opened');
  context.go(AppRouter.statistics);
}

void openHomeInForm(BuildContext context) =>
    context.push(AppRouter.playerPlusInForm);

Future<void> openHomeProfile(BuildContext context) async {
  AppAnalytics.logEvent('profile_settings_opened');
  await Navigator.of(context).push(
    MaterialWithModalsPageRoute(
      builder: (context) => const ProfileSettingsPage(),
    ),
  );
  if (context.mounted) await _refreshJoinRequests(context);
}

Future<void> openHomeJoinRequests(BuildContext context) async {
  await context.push(AppRouter.teamJoinRequests);
  if (context.mounted) await _refreshJoinRequests(context);
}

/// Requests may have been approved on the page just closed.
Future<void> _refreshJoinRequests(BuildContext context) async {
  final teamId = context.read<AuthCubit>().state.user?.teamDetails?.id;
  if (teamId != null) {
    await context.read<HomeCubit>().loadPendingJoinRequests(teamId);
  }
}
