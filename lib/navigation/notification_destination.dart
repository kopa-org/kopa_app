import 'package:kopa/navigation/app_router.dart';

/// Resolves push taps, keeping season actions scoped to the current team.
String? notificationDestination(
  Map<String, dynamic> data, {
  required int? currentTeamId,
}) {
  switch (data['type']) {
    case 'new_season_available':
    case 'new_season_ready':
      final teamId = int.tryParse((data['team_id'] ?? '').toString());
      if (teamId == null || teamId != currentTeamId) return null;
      return data['type'] == 'new_season_available'
          ? AppRouter.profileSettings
          : AppRouter.match;
    case 'team_join_request':
      return AppRouter.teamJoinRequests;
    case 'match_calendar_changed':
    case 'match_lineup_revealed':
    case 'waitlist_promoted':
    case 'selected_for_match':
    case 'signup_nudge':
    // "You have a task at this match": the task is on the match page.
    case 'match_task':
      final matchId = int.tryParse(
        (data['match_id'] ?? data['event_id'] ?? '').toString(),
      );
      return matchId == null ? null : AppRouter.matchDetailsPath(matchId);
    case 'fine_reminder':
    case 'fine_given':
      return AppRouter.fineBox;
    default:
      return null;
  }
}
