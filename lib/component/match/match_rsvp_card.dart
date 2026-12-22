import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/match/attendance_response_dropdown.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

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

  /// Shown as a status that can be changed, rather than as a question.
  bool get isAnswered =>
      this == attending || this == notSelected || this == declined;

  /// The player's status in words, e.g. "Du er udtaget".
  String label(AppLocalizations l10n, {required bool coachPicks}) =>
      switch (this) {
        MatchRsvpStatus.pending => l10n.matchRsvpAwaitingResponse,
        MatchRsvpStatus.awaitingSelection ||
        MatchRsvpStatus.available =>
          l10n.matchSquadAvailableTitle,
        MatchRsvpStatus.attending =>
          coachPicks ? l10n.matchRsvpYouAreSelected : l10n.homeAttendanceGoing,
        MatchRsvpStatus.notSelected => l10n.matchRsvpYouAreNotSelected,
        MatchRsvpStatus.declined => l10n.homeAttendanceDeclined,
      };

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

  AttendanceResponseTone get tone => switch (this) {
        MatchRsvpStatus.attending => AttendanceResponseTone.positive,
        MatchRsvpStatus.declined => AttendanceResponseTone.negative,
        MatchRsvpStatus.notSelected => AttendanceResponseTone.neutral,
        _ => AttendanceResponseTone.waiting,
      };
}

/// Works out [userId]'s status from what the server says about the match.
MatchRsvpStatus matchRsvpStatusFor(MatchDetails match, int userId) {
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

  final selected = match.isCurrentUserSelected;

  // The coach picks from the whole squad: picked, or simply available. Being
  // left out only counts once the team is published; until then the coach
  // may still be working on it.
  if (match.usesSquadSelection) {
    if (selected == true) return MatchRsvpStatus.attending;
    if (selected == false && match.lineupVisible) {
      return MatchRsvpStatus.notSelected;
    }
    return MatchRsvpStatus.available;
  }

  final signedUp = match.isCurrentUserAttending == true ||
      match.isCurrentUserRegistered ||
      attendance?.isAttending == true;
  if (!signedUp) return MatchRsvpStatus.pending;

  if (match.usesTeamLeaderSelection) {
    if (selected == null) return MatchRsvpStatus.awaitingSelection;
    if (selected == false) return MatchRsvpStatus.notSelected;
  }

  return MatchRsvpStatus.attending;
}

class MatchRsvpCard extends StatelessWidget {
  final MatchRsvpStatus status;
  final bool isTraining;
  final bool isSaving;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  /// The coach decides who plays, so the wording is "available" and
  /// "selected" instead of "signed up".
  final bool coachPicks;

  const MatchRsvpCard({
    super.key,
    required this.status,
    this.isTraining = false,
    required this.isSaving,
    required this.onAccept,
    required this.onDecline,
    this.coachPicks = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final titleStyle = styles.body1.copyWith(fontSize: 16, height: 20 / 16);
    final hintStyle = styles.body3
        .copyWith(fontSize: 11, height: 14 / 11, color: colors.grey5);

    // No card chrome: the RSVP sits directly on the page background.
    return KeyedSubtree(
      key: const ValueKey('match-rsvp-card'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status == MatchRsvpStatus.pending) ...[
            Row(children: [
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      coachPicks
                          ? l10n.matchRsvpAvailabilityQuestion
                          : l10n.matchRsvpQuestion,
                      style: titleStyle),
                  const SizedBox(height: 3),
                  Text(
                      coachPicks
                          ? l10n.matchRsvpAvailabilityHint
                          : l10n.matchRsvpHint,
                      style: hintStyle),
                ],
              )),
              const SizedBox(width: 10),
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 145),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: colors.warningSurface,
                        borderRadius: BorderRadius.circular(999)),
                    child: Text(l10n.matchRsvpAwaitingResponse,
                        textAlign: TextAlign.center,
                        style: styles.body3.copyWith(
                            fontSize: 10,
                            height: 13 / 10,
                            color: colors.warningForeground)),
                  )),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                  child: _choice(
                      context, l10n.matchDetailsRsvpDecline, onDecline,
                      accept: false)),
              const SizedBox(width: 10),
              Expanded(
                  child: _choice(
                      context,
                      coachPicks
                          ? l10n.matchRsvpAvailableAccept
                          : l10n.matchDetailsRsvpAccept,
                      onAccept,
                      accept: true)),
            ]),
          ] else if (status.isAvailable) ...[
            Text(l10n.matchSquadAvailableTitle, style: titleStyle),
            const SizedBox(height: 3),
            Text(l10n.matchSquadAvailableBody, style: hintStyle),
            const SizedBox(height: 14),
            _choice(context, l10n.matchSquadWithdraw, onDecline, accept: false),
          ] else
            AttendanceResponseDropdown(
              coachPicks: coachPicks,
              currentResponse: status != MatchRsvpStatus.declined,
              statusLabel: status.label(l10n, coachPicks: coachPicks),
              tone: status.tone,
              isSaving: isSaving,
              onAccept: onAccept,
              onDecline: onDecline,
              statusKey: const ValueKey('match-details-rsvp-status'),
              alignment: Alignment.center,
            ),
        ],
      ),
    );
  }

  /// Saying no is red, so it is never mistaken for the way in.
  Widget _choice(BuildContext context, String label, VoidCallback onPressed,
      {required bool accept}) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    return CupertinoButton(
      key: ValueKey(accept ? 'match-rsvp-accept' : 'match-rsvp-decline'),
      padding: EdgeInsets.zero,
      minimumSize: const Size(0, 44),
      onPressed: isSaving ? null : onPressed,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: accept ? colors.grass : colors.errorSurface,
          border: Border.all(color: accept ? colors.grass : colors.error),
          borderRadius: BorderRadius.circular(12),
        ),
        child: isSaving
            ? const AppSpinner()
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (accept) ...[
                  SvgPicture.asset('assets/icons/match/rsvp_accept.svg',
                      width: 16, height: 16),
                  const SizedBox(width: 7),
                ],
                Flexible(
                    child: Text(label,
                        textAlign: TextAlign.center,
                        style: styles.bodyBold.copyWith(
                            fontSize: 13,
                            height: 16 / 13,
                            color: accept
                                ? colors.white
                                : colors.errorForeground))),
              ]),
      ),
    );
  }
}
