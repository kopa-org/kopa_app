import 'package:kopa/model/team_logo_design.dart';

class TeamDetails {
  static const String firstComeFirstServed = 'first_come_first_served';
  static const String teamLeaderSelection = 'team_leader_selection';

  /// The leader picks from the whole squad; players only withdraw.
  static const String squadSelection = 'squad_selection';

  final TeamLogoDesign logoDesign;
  final int id;
  final String title;
  final int playerCount;
  final int? defaultMeetingOffsetMinutes;

  /// Signup limit for first-come-first-served teams; null means no limit.
  final int? maxSignups;
  final String rsvpSelectionMode;

  /// Optional features Kopa has given the team access to ("statistics",
  /// "fine_box"), whether or not the team uses them.
  final List<String> availableFeatures;

  /// The available features the team leader has switched off for the team.
  final List<String> disabledFeatures;
  final DateTime createdAt;
  final DateTime updatedAt;

  TeamDetails({
    required this.id,
    required this.title,
    this.playerCount = 7,
    this.logoDesign = TeamLogoDesign.defaultDesign,
    this.defaultMeetingOffsetMinutes,
    this.maxSignups,
    this.rsvpSelectionMode = firstComeFirstServed,
    this.availableFeatures = const [],
    this.disabledFeatures = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory TeamDetails.fromJson(Map<String, dynamic> json) {
    return TeamDetails(
      id: json['id'],
      title: json['title'],
      playerCount: json['player_count'] ?? 7,
      logoDesign: TeamLogoDesign.fromJson(json),
      defaultMeetingOffsetMinutes: json['default_meeting_offset_minutes'],
      maxSignups: json['max_signups'] as int?,
      rsvpSelectionMode:
          json['rsvp_selection_mode'] as String? ?? firstComeFirstServed,
      availableFeatures: _strings(json['available_features']),
      disabledFeatures: _strings(json['disabled_features']),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  static List<String> _strings(Object? value) =>
      value is List ? value.whereType<String>().toList() : const [];
}
