import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/model/match_details.dart';

/// Where a player stands for an event, and what a yes from them means.
class MatchAnswer {
  final MatchRsvpStatus status;

  /// The coach decides who plays, so a yes means "available".
  final bool coachPicks;

  /// 1-based place on the waitlist, or null when not waiting.
  final int? queuePosition;

  /// All places are taken, so a yes means joining the waitlist.
  final bool isFull;

  const MatchAnswer({
    required this.status,
    this.coachPicks = false,
    this.queuePosition,
    this.isFull = false,
  });

  /// What [going] leads to when the answer is saved but the event could not
  /// be loaded again.
  factory MatchAnswer.saved(MatchDetails match, {required bool going}) {
    final coachPicks = match.coachPicksTeam;
    return MatchAnswer(
      coachPicks: coachPicks,
      status: !going
          ? MatchRsvpStatus.declined
          : coachPicks
              ? MatchRsvpStatus.available
              : MatchRsvpStatus.attending,
    );
  }

  factory MatchAnswer.of(MatchDetails match, int userId) {
    final limit = match.usesWaitlist ? match.maxSignups : null;
    return MatchAnswer(
      status: matchRsvpStatusFor(match, userId),
      coachPicks: match.coachPicksTeam,
      queuePosition: match.waitlistPosition(userId),
      isFull: limit != null && match.registeredCount >= limit,
    );
  }
}
