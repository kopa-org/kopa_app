import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/home/home_actions.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/component/home/missing_result_hero.dart';
import 'package:kopa/component/home/season_over_hero.dart';
import 'package:kopa/component/home/season_wrapped_teaser.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/cubits/home_cubit.dart';
import 'package:kopa/cubits/home_state.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/wrapped/season_wrapped_page.dart';
import 'package:kopa/utils/app_analytics.dart';

/// What Home shows once no match is left on the schedule, in order: enter the
/// missing result, then the season's Wrapped, then the season-over/import.
class HomeSeasonEnd extends StatelessWidget {
  final HomeState state;
  final UserDetails currentUser;

  const HomeSeasonEnd({
    super.key,
    required this.state,
    required this.currentUser,
  });

  @override
  Widget build(BuildContext context) {
    final teamId = currentUser.teamDetails?.id ?? 0;
    final missing = matchesMissingResult(state.matches, DateTime.now());
    if (missing.isNotEmpty) {
      return MissingResultHero(
        match: missing.first,
        otherMissing: missing.length - 1,
        canEnterResult: currentUser.canManageTeam,
        onEnterResult: () {
          AppAnalytics.logEvent('season_end_result_entry_opened');
          enterHomeMatchResult(context, missing.first);
        },
      );
    }

    final wrapped = state.seasonWrapped;
    if (wrapped == null && state.isLoadingSeasonWrapped) {
      return const LoadingIndicator();
    }

    final hasWrapped = wrapped != null && wrapped.available;
    void openWrapped() {
      context.read<HomeCubit>().markSeasonWrappedSeen(teamId);
      SeasonWrappedPage.open(
        context,
        wrapped: wrapped!,
        teamId: teamId,
        currentUserId: currentUser.id,
        canCustomize: currentUser.canManageTeam,
      ).then((_) {
        // A team leader may have changed the categories inside the story.
        if (context.mounted && currentUser.canManageTeam) {
          context.read<HomeCubit>().loadSeasonWrapped(teamId);
        }
      });
    }

    if (hasWrapped && state.hasSeenSeasonWrapped == false) {
      return SeasonWrappedTeaser(
        onOpen: openWrapped,
        onSkip: () {
          AppAnalytics.logEvent('season_wrapped_skipped');
          context.read<HomeCubit>().markSeasonWrappedSeen(teamId);
        },
      );
    }

    return SeasonOverHero(
      matches: state.matches,
      currentUser: currentUser,
      outlook: state.seasonOutlook,
      isChecking: state.isCheckingSeasonOutlook,
      onOpenWrapped: hasWrapped ? openWrapped : null,
    );
  }
}
