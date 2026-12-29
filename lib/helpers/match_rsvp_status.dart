import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/match_details.dart';

/// Where a player stands for one match or training.
///
/// When players sign themselves up ("Først til mølle") they go from
/// [pending] to [attending] or [declined]. When the coach picks the team they
/// are [available] or [awaitingSelection] until the coach decides, and then
/// [attending] (selected) or [notSelected].
enum MatchRsvpStatus {
  pending,

  /// Signed up as available; the coach has not decided yet.
  awaitingSelection,

  /// Signed up, or selected when the coach picks the team.
  attending,
  declined,

  /// The coach picks from the whole squad and has not picked this player
  /// (yet). The player can only withdraw.
  available,

  /// The coach left this player out of the team.
  notSelected;

  /// The player is available and waits for the coach.
  bool get isAvailable => this == awaitingSelection || this == available;

  /// The same status without "you", for a table row or a badge.
  String shortLabel(AppLocalizations l10n, {required bool coachPicks}) =>
      switch (this) {
        MatchRsvpStatus.pending => l10n.uiNoResponse,
        MatchRsvpStatus.awaitingSelection ||
        MatchRsvpStatus.available =>
          l10n.matchSquadAvailableStatus,
        MatchRsvpStatus.attending => coachPicks
            ? l10n.matchSquadSelectedStatus
            : l10n.matchDetailsRsvpRegistered,
        MatchRsvpStatus.notSelected => l10n.matchTasksNotSelected,
        MatchRsvpStatus.declined => l10n.uiDeclined,
      };
}

/// Works out [userId]'s status from what the server says about the match.
///
/// Until a picked team is shown to everybody, players only know that they are
/// available; pass [seesHiddenTeam] for a leader. The exception is a player
/// the coach picked from the squad, who was told so by a notification.
MatchRsvpStatus matchRsvpStatusFor(
  MatchDetails match,
  int userId, {
  bool seesHiddenTeam = false,
}) {
  EventAttendanceDetails? attendance;
  for (final candidate in match.attendanceDetailsList ?? const []) {
    if (candidate.userDetails.id == userId) {
      attendance = candidate;
      break;
    }
  }

  if (match.isCurrentUserAttending == false ||
      attendance?.isAttending == false) {
    return MatchRsvpStatus.declined;
  }

  final signedUp = match.isCurrentUserAttending == true ||
      match.isCurrentUserRegistered ||
      attendance?.isAttending == true;

  // Where the coach picks, that is for matches. At a training everybody who
  // comes is in, and with "Træneren udtager" nobody even has to sign up.
  if (!match.coachPicksTeam) {
    return signedUp || match.usesSquadSelection
        ? MatchRsvpStatus.attending
        : MatchRsvpStatus.pending;
  }

  final selected = match.isCurrentUserSelected;

  // Being left out only counts once the team is shown; until then the coach
  // may still be working on it.
  if (match.usesSquadSelection) {
    if (selected == true) return MatchRsvpStatus.attending;
    if (selected == false && match.lineupVisible) {
      return MatchRsvpStatus.notSelected;
    }
    return MatchRsvpStatus.available;
  }

  if (!signedUp) return MatchRsvpStatus.pending;

  final isShown = match.lineupVisible;
  if (selected == null || (!isShown && !seesHiddenTeam)) {
    return MatchRsvpStatus.awaitingSelection;
  }
  if (selected) return MatchRsvpStatus.attending;
  return isShown
      ? MatchRsvpStatus.notSelected
      : MatchRsvpStatus.awaitingSelection;
}
