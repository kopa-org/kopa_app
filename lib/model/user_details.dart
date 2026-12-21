import 'package:kopa/model/team_details.dart';

class UserDetails {
  final int id;
  final String name;
  final String email;
  final bool isTeamOwner;
  final bool isFineAdmin;
  final bool isAdmin;
  final int roleId;
  final DateTime? dateOfBirth;
  final String? position;

  /// False for a team leader or coach who runs the team without playing:
  /// they are not asked whether they can come to matches and cannot be
  /// picked. Players always play.
  final bool playsMatches;
  final DateTime createdAt;
  final DateTime updatedAt;
  final TeamDetails? teamDetails;
  final UserOnboardingState? onboardingState;

  UserDetails(
      {required this.id,
      required this.name,
      required this.email,
      required this.isTeamOwner,
      this.isFineAdmin = false,
      this.isAdmin = false,
      required this.roleId,
      this.dateOfBirth,
      this.position,
      this.playsMatches = true,
      required this.createdAt,
      required this.updatedAt,
      required this.teamDetails,
      this.onboardingState});

  factory UserDetails.fromJson(Map<String, dynamic> json) {
    return UserDetails(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      isTeamOwner: json['is_team_owner'],
      isFineAdmin: json['is_fine_admin'] ?? false,
      isAdmin: json['is_admin'] ?? false,
      roleId: json['role_id'],
      dateOfBirth: json['date_of_birth'] == null
          ? null
          : DateTime.tryParse(json['date_of_birth']),
      position: json['position'],
      playsMatches: json['plays_matches'] != false,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      teamDetails: json['team_details'] == null
          ? null
          : TeamDetails.fromJson(json['team_details']),
      onboardingState: json['onboarding_state'] == null
          ? null
          : UserOnboardingState.fromJson(json['onboarding_state']),
    );
  }

  UserDetails withTeamRole(bool isTeamLeader, {bool? isFineAdmin}) =>
      UserDetails(
        id: id,
        name: name,
        email: email,
        isTeamOwner: isTeamLeader,
        isFineAdmin: isFineAdmin ?? this.isFineAdmin,
        isAdmin: isAdmin,
        roleId: roleId,
        dateOfBirth: dateOfBirth,
        position: position,
        // Only leaders can step back from playing.
        playsMatches: !isTeamLeader || playsMatches,
        createdAt: createdAt,
        updatedAt: updatedAt,
        teamDetails: teamDetails,
        onboardingState: onboardingState,
      );

  /// The same user with their team's details replaced, after a team setting
  /// was saved.
  UserDetails withTeam(TeamDetails team) => UserDetails(
        id: id,
        name: name,
        email: email,
        isTeamOwner: isTeamOwner,
        isFineAdmin: isFineAdmin,
        isAdmin: isAdmin,
        roleId: roleId,
        dateOfBirth: dateOfBirth,
        position: position,
        playsMatches: playsMatches,
        createdAt: createdAt,
        updatedAt: updatedAt,
        teamDetails: team,
        onboardingState: onboardingState,
      );

  bool get canManageTeam => isTeamOwner || isAdmin;

  /// Fine admins give fines, manage fine types and record withdrawals. Team
  /// leaders can always do the same.
  bool get canManageFines => isFineAdmin || canManageTeam;
}

class UserOnboardingState {
  final String status;
  final UserPendingJoinRequest? joinRequest;

  const UserOnboardingState({
    required this.status,
    this.joinRequest,
  });

  bool get isComplete => status == 'complete';
  bool get needsOnboarding => status == 'needs_onboarding';
  bool get isWaitingApproval => status == 'waiting_approval';

  factory UserOnboardingState.fromJson(Map<String, dynamic> json) {
    return UserOnboardingState(
      status: json['status'] ?? 'needs_onboarding',
      joinRequest: json['join_request'] == null
          ? null
          : UserPendingJoinRequest.fromJson(json['join_request']),
    );
  }
}

class UserPendingJoinRequest {
  final int id;
  final String status;
  final int teamId;
  final String? teamTitle;
  final String? leaderName;

  const UserPendingJoinRequest({
    required this.id,
    required this.status,
    required this.teamId,
    this.teamTitle,
    this.leaderName,
  });

  factory UserPendingJoinRequest.fromJson(Map<String, dynamic> json) {
    return UserPendingJoinRequest(
      id: json['id'],
      status: json['status'] ?? 'pending',
      teamId: json['team_id'],
      teamTitle: json['team_title'],
      leaderName: json['leader_name'],
    );
  }
}
