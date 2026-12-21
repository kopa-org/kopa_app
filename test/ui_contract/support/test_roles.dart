import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/user_details.dart';

/// The team roles the app distinguishes. Every screen contract is checked
/// once per role.
enum TestRole {
  /// A regular squad member.
  player,

  /// Gives fines and manages the fine box, otherwise a player.
  fineAdmin,

  /// Team owner: manages matches, the squad, settings and the fine box.
  teamLeader,

  /// A Kopa admin who isn't the team's leader. For now an admin has exactly
  /// a team leader's permissions; give it its own role sets in the contracts
  /// once that changes.
  admin;

  /// The same user id for every role, so fixtures that point at "me" (fines,
  /// RSVPs, the roster) line up whichever role is under test.
  static const userId = 1;

  UserDetails get user => UserDetails(
        id: userId,
        name: 'Mads Testesen',
        email: 'mads@kopa.test',
        isTeamOwner: this == teamLeader,
        isFineAdmin: this == fineAdmin,
        isAdmin: this == admin,
        roleId: 2,
        createdAt: DateTime.utc(2025, 1, 1),
        updatedAt: DateTime.utc(2025, 1, 1),
        teamDetails: testTeam,
        onboardingState: const UserOnboardingState(status: 'complete'),
      );
}

final testTeam = TeamDetails(
  id: 10,
  title: 'Kopa FC',
  createdAt: DateTime.utc(2025, 1, 1),
  updatedAt: DateTime.utc(2025, 1, 1),
);
