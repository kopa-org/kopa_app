import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/model/user_details.dart';

/// Who is in for one match or training, as [me] may see it.
///
/// The three ways to sign up end in the same few lists: "Først til mølle"
/// has players and maybe a waitlist; when a leader or coach picks, there are
/// players to pick from until a team is picked, and then a team and the rest.
class MatchTeam {
  final MatchDetails match;
  final UserDetails me;

  /// Null while it is still loading.
  final List<UserDetails>? squad;

  const MatchTeam({required this.match, required this.me, this.squad});

  bool get isLeader => me.canManageTeam;

  bool get isShownToAll => match.lineupVisible;

  /// Somebody has been picked. A leader who signs up counts as picked at
  /// once, so a picked leader alone is not a team yet.
  bool get isPicked =>
      match.coachPicksTeam &&
      match.attendingAttendanceDetails.any((attendance) =>
          attendance.isSelected == true &&
          (match.usesSquadSelection ||
              match.lineupVisible ||
              !attendance.userDetails.canManageTeam));

  /// The picked team, and not everybody who can play, is what [me] sees.
  bool get showsPicked => isPicked && (isShownToAll || isLeader);

  /// Picked, but still only for the leaders.
  bool get isHidden => isPicked && !isShownToAll;

  List<MatchPlayer> get _loanPlayers => [
        for (final player in match.externalPlayerDetailsList ?? const [])
          MatchPlayer.external(player),
      ];

  /// The players who are in: signed up, picked, or available to be picked.
  /// [me] comes first.
  List<MatchPlayer> get players => _meFirst([
        ...showsPicked
            ? _picked
            : match.coachPicksTeam || match.usesSquadSelection
                ? pickable
                : _signedUp,
        ..._loanPlayers,
      ]);

  List<MatchPlayer> get _signedUp {
    final waiting = {for (final a in match.waitlist) a.id};
    return _of(match.attendingAttendanceDetails
        .where((attendance) => !waiting.contains(attendance.id)));
  }

  List<MatchPlayer> get _picked => _of(match.attendingAttendanceDetails
      .where((attendance) => attendance.isSelected == true));

  /// The team's own players a leader can pick from.
  List<MatchPlayer> get pickable {
    final squad = this.squad;
    // The only answers here are the picked players and those who withdrew, so
    // showing them before the squad is loaded would give away a hidden team.
    if (match.usesSquadSelection && squad == null) return const [];
    if (!match.usesSquadSelection || squad == null) {
      return _meFirst(_of(match.attendingAttendanceDetails));
    }
    final withdrawn = {
      for (final a in match.declinedAttendanceDetails) a.userDetails.id,
    };
    final available = [
      for (final member in squad)
        if (_isAsked(member) && !withdrawn.contains(member.id)) member,
    ];
    // Nobody signed up, so there is no order to keep: from the goalkeeper
    // and up the pitch.
    return _meFirst([
      for (final line in PlayerLine.values)
        for (final member in available)
          if (PlayerLine.of(member.position) == line) MatchPlayer.user(member),
    ]);
  }

  Set<int> get pickedUserIds =>
      isPicked ? {for (final player in _picked) player.userId!} : const <int>{};

  /// In line for a place, first in line first.
  List<MatchPlayer> get waitlist => _of(match.waitlist);

  /// Could play but is not on the picked team.
  List<MatchPlayer> get notPicked {
    if (!showsPicked) return const [];
    final picked = pickedUserIds;
    return [
      for (final player in pickable)
        if (!picked.contains(player.userId)) player,
    ];
  }

  /// Nobody is asked when the coach picks from the whole squad.
  List<MatchPlayer> get missingAnswer {
    if (match.usesSquadSelection) return const [];
    final answered = {
      for (final a
          in match.attendanceDetailsList ?? const <EventAttendanceDetails>[])
        a.userDetails.id,
    };
    return _meFirst([
      for (final member in squad ?? const <UserDetails>[])
        if (_isAsked(member) && !answered.contains(member.id))
          MatchPlayer.user(member),
    ]);
  }

  List<MatchPlayer> get declined =>
      _meFirst(_of(match.declinedAttendanceDetails));

  /// All places are taken, so the next one goes on the waitlist.
  bool get isFull =>
      match.usesWaitlist &&
      // The count alone is known before the players are loaded.
      (match.registeredCount >= match.maxSignups! ||
          _signedUp.length + _loanPlayers.length >= match.maxSignups!);

  /// [me]'s own answer, in step with the lists above.
  MatchRsvpStatus get status {
    final status = matchRsvpStatusFor(
      match,
      me.id,
      seesHiddenTeam: isLeader,
    );
    if (!match.coachPicksTeam) return status;
    final wasDecided = status == MatchRsvpStatus.attending ||
        status == MatchRsvpStatus.notSelected;
    if (!isPicked && wasDecided) return MatchRsvpStatus.awaitingSelection;
    if (isPicked && isShownToAll && status.isAvailable) {
      return MatchRsvpStatus.notSelected;
    }
    return status;
  }

  int? get queuePosition => match.waitlistPosition(me.id);

  /// A leader who does not play matches is only asked about trainings.
  bool get canAnswer => _isAsked(me);

  /// A leader can remind the others who have not answered, until it starts.
  bool canNudgeAt(DateTime now) =>
      isLeader &&
      match.date.isAfter(now) &&
      missingAnswer.any((player) => player.userId != me.id);

  bool isMe(MatchPlayer player) => player.userId == me.id;

  bool _isAsked(UserDetails member) => match.isTraining || member.playsMatches;

  static List<MatchPlayer> _of(Iterable<EventAttendanceDetails> attendances) =>
      [for (final a in attendances) MatchPlayer.user(a.userDetails)];

  List<MatchPlayer> _meFirst(List<MatchPlayer> players) => [
        ...players.where(isMe),
        ...players.where((player) => !isMe(player)),
      ];
}
