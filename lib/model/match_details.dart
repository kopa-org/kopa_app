import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/event_type.dart';
import 'package:kopa/model/player_rating_summary.dart';
import 'package:kopa/model/user_details.dart';

class MatchDetails {
  static const Duration resultReminderDelay = Duration(minutes: 30);
  static const String matchType = 'MATCH';
  static const String trainingType = 'TRAINING';
  static const String firstComeFirstServed = 'first_come_first_served';
  static const String teamLeaderSelection = 'team_leader_selection';
  static const String squadSelection = 'squad_selection';

  final int id;
  final String type;
  final String? homeTeam;
  final String? awayTeam;
  final DateTime date;
  final DateTime? meetingTime;
  final String location;
  final String? category;
  final String? notes;
  final MatchPollDetails? matchPollDetails;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? homeTeamScore;
  final int? awayTeamScore;
  final bool? isHomeTeam;
  final bool isCurrentUserRegistered;
  final bool? isCurrentUserAttending;
  final bool? isCurrentUserSelected;
  final int registeredCount;
  final int unavailableCount;

  /// From the match list, for teams where the coach picks: own players who
  /// are selected, those the coach can still pick, and loan players. Null
  /// when the match was loaded with its full attendance list instead.
  final int? selectedCount;
  final int? availableCount;
  final int? externalPlayerCount;
  final int teamPlayerCount;
  final String rsvpSelectionMode;

  /// Signup limit; only set for first-come-first-served teams with a limit.
  final int? maxSignups;

  /// When a leader last nudged the players who have not answered.
  final DateTime? signupNudgedAt;
  final String formation;
  final bool lineupVisible;
  final double? latitude;
  final double? longitude;
  final List<EventAttendanceDetails>? attendanceDetailsList;
  final List<ExternalPlayerDetails>? externalPlayerDetailsList;
  final List<MatchEventDetails>? matchEventDetailsList;
  final List<PlayerRatingSummary>? playerRatingDetailsList;

  MatchDetails({
    required this.id,
    this.type = 'MATCH',
    this.homeTeam,
    this.awayTeam,
    required this.date,
    this.meetingTime,
    required this.location,
    this.category,
    required this.createdAt,
    required this.updatedAt,
    this.notes,
    this.matchPollDetails,
    this.homeTeamScore,
    this.awayTeamScore,
    this.isHomeTeam,
    this.isCurrentUserRegistered = false,
    this.isCurrentUserAttending,
    this.isCurrentUserSelected,
    this.registeredCount = 0,
    this.unavailableCount = 0,
    this.selectedCount,
    this.availableCount,
    this.externalPlayerCount,
    this.teamPlayerCount = 7,
    this.rsvpSelectionMode = firstComeFirstServed,
    this.maxSignups,
    this.signupNudgedAt,
    this.formation = '2-3-1',
    this.lineupVisible = false,
    this.latitude,
    this.longitude,
    this.attendanceDetailsList = const [],
    this.externalPlayerDetailsList = const [],
    this.matchEventDetailsList = const [],
    this.playerRatingDetailsList = const [],
  });

  factory MatchDetails.fromJson(Map<String, dynamic> json) {
    return MatchDetails(
      id: json['id'],
      type: json['type'] ?? 'MATCH',
      homeTeam: json['home_team'],
      awayTeam: json['away_team'],
      date: _parseEventDate(json['date']),
      meetingTime: _parseMeetingTime(json['meeting_time']),
      location: json['location'],
      category: json['category'] as String?,
      notes: json['notes'],
      matchPollDetails: json['match_poll'] != null
          ? MatchPollDetails.fromJson(json['match_poll'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      homeTeamScore: json['home_team_score'],
      awayTeamScore: json['away_team_score'],
      isHomeTeam: json['is_home_team'],
      isCurrentUserRegistered: json['is_current_user_registered'] ?? false,
      isCurrentUserAttending: json['is_current_user_attending'],
      isCurrentUserSelected: json['is_current_user_selected'],
      registeredCount: json['registered_count'] ?? 0,
      unavailableCount: json['unavailable_count'] ?? 0,
      selectedCount: json['selected_count'] as int?,
      availableCount: json['available_count'] as int?,
      externalPlayerCount: json['external_player_count'] as int?,
      teamPlayerCount: json['team_player_count'] ?? 7,
      rsvpSelectionMode:
          json['rsvp_selection_mode'] as String? ?? firstComeFirstServed,
      maxSignups: json['max_signups'] as int?,
      signupNudgedAt: json['signup_nudged_at'] == null
          ? null
          : DateHelper.parseServerTimestamp(json['signup_nudged_at']),
      formation: json['formation'] ?? '2-3-1',
      lineupVisible: json['lineup_visible'] ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      attendanceDetailsList: json['attendance_details_list'] != null
          ? List<EventAttendanceDetails>.from(json['attendance_details_list']
              .map((x) => EventAttendanceDetails.fromJson(x)))
          : [],
      externalPlayerDetailsList: json['external_player_details_list'] != null
          ? List<ExternalPlayerDetails>.from(
              json['external_player_details_list']
                  .map((x) => ExternalPlayerDetails.fromJson(x)))
          : [],
      matchEventDetailsList: json['match_event_details_list'] != null
          ? MatchEventDetails.listFromJson(json['match_event_details_list'])
          : [],
      playerRatingDetailsList: json['player_rating_details_list'] != null
          ? List<PlayerRatingSummary>.from(json['player_rating_details_list']
              .map((x) => PlayerRatingSummary.fromJson(x)))
          : [],
    );
  }

  String get matchName {
    if (isTraining) return currentL10n.eventTraining;
    return '${homeTeam ?? "?"} vs ${awayTeam ?? "?"}';
  }

  bool get isTraining => kopaEventTypeFromApi(type).isTraining;

  bool get isMatch => !isTraining;

  bool get hasFinalScore {
    return homeTeamScore != null && awayTeamScore != null;
  }

  bool get usesTeamLeaderSelection => rsvpSelectionMode == teamLeaderSelection;

  /// The leader picks from the whole squad. Players do not sign up; everybody
  /// is available until they withdraw.
  bool get usesSquadSelection => rsvpSelectionMode == squadSelection;

  /// The coach decides who plays ("Holdlederen vælger" or "Træneren
  /// udtager"), so players are available and then selected, never simply
  /// signed up. Nobody is picked for a training.
  bool get coachPicksTeam =>
      isMatch && (usesTeamLeaderSelection || usesSquadSelection);

  /// Attending players who are not selected are on a waitlist and move up
  /// automatically when a spot frees.
  bool get usesWaitlist =>
      rsvpSelectionMode == firstComeFirstServed && maxSignups != null;

  bool get hasMatchBeenPlayed => isMatch && hasFinalScore;

  /// Whether the team named [ownTeamName] is the home side, or null when
  /// nothing tells.
  ///
  /// Decided as the backend's `TeamSide` does: by the team's name when only
  /// one side contains it (so "Kopa IF (1)" still counts as "Kopa IF"),
  /// otherwise, as in a club derby, by the stored flag. Every screen that
  /// shows a win or a loss must go through this, so they cannot disagree.
  bool? ownTeamIsHomeOrNull(String? ownTeamName) {
    final ownName = _compactTeamName(ownTeamName);
    if (ownName.isNotEmpty) {
      final home = _containsTeamName(homeTeam, ownName);
      final away = _containsTeamName(awayTeam, ownName);
      if (home && !away) return true;
      if (away && !home) return false;
    }
    return isHomeTeam;
  }

  /// As [ownTeamIsHomeOrNull], treating an unknown side as home.
  bool isOwnTeamHome(String? ownTeamName) =>
      ownTeamIsHomeOrNull(ownTeamName) ?? true;

  /// The final score from the team's side, or null without a final score.
  ({int own, int opponent})? scoresFor(String? ownTeamName) {
    final home = homeTeamScore;
    final away = awayTeamScore;
    if (home == null || away == null) return null;
    return isOwnTeamHome(ownTeamName)
        ? (own: home, opponent: away)
        : (own: away, opponent: home);
  }

  /// The other team's name.
  String? opponentName(String? ownTeamName) =>
      isOwnTeamHome(ownTeamName) ? awayTeam : homeTeam;

  bool shouldPromptForResultAt(DateTime now) {
    return isMatch &&
        !hasFinalScore &&
        !now.isBefore(date.add(resultReminderDelay));
  }

  bool canSetFinalScore(UserDetails user, {DateTime? now}) {
    // Keep the optional clock for callers that provide deterministic timing;
    // result entry is intentionally not gated by it.
    return isMatch && !hasFinalScore;
  }

  List<EventAttendanceDetails> get attendingAttendanceDetails {
    return (attendanceDetailsList ?? [])
        .where((attendance) => attendance.isAttending)
        .toList();
  }

  /// Attending players waiting for a spot, earliest signup first (the order
  /// the server promotes them in). Empty when the team has no signup limit.
  List<EventAttendanceDetails> get waitlist {
    if (!usesWaitlist) return const [];
    return attendingAttendanceDetails
        .where((attendance) => attendance.isSelected == null)
        .toList()
      ..sort((a, b) {
        final byTime = a.updatedAt.compareTo(b.updatedAt);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
  }

  /// 1-based waitlist position for [userId], or null when not waiting.
  int? waitlistPosition(int userId) {
    final index = waitlist.indexWhere((a) => a.userDetails.id == userId);
    return index < 0 ? null : index + 1;
  }

  List<EventAttendanceDetails> get declinedAttendanceDetails {
    return (attendanceDetailsList ?? [])
        .where((attendance) => !attendance.isAttending)
        .toList();
  }

  Duration get countdown => date.difference(DateTime.now());
}

DateTime? _parseMeetingTime(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  final re = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$');
  final m = re.firstMatch(s);
  if (m != null) {
    final h = int.parse(m.group(1) ?? '0');
    final mm = int.parse(m.group(2) ?? '0');
    final ss = m.group(3) != null ? int.parse(m.group(3)!) : 0;
    return DateTime.utc(1970, 1, 1, h, mm, ss);
  }
  // Ellers prøv ISO
  return DateTime.parse(s);
}

DateTime _parseEventDate(dynamic v) {
  return DateTime.parse(v.toString()).toLocal();
}

bool _containsTeamName(String? fixtureName, String ownName) {
  final name = _compactTeamName(fixtureName);
  return name.isNotEmpty && (name.contains(ownName) || ownName.contains(name));
}

String _compactTeamName(String? name) => (name ?? '')
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');
