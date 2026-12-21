// The permission rules every role-gated screen builds on. If one of these
// changes on purpose, update the screen contracts in test/ui_contract too.
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/model/user_details.dart';

UserDetails _user({
  bool leader = false,
  bool fineAdmin = false,
  bool admin = false,
}) =>
    UserDetails(
      id: 1,
      name: 'Test',
      email: 'test@kopa.test',
      isTeamOwner: leader,
      isFineAdmin: fineAdmin,
      isAdmin: admin,
      roleId: 2,
      createdAt: DateTime.utc(2025),
      updatedAt: DateTime.utc(2025),
      teamDetails: null,
    );

void main() {
  group('permission matrix', () {
    final cases = <String, (UserDetails, bool manageTeam, bool manageFines)>{
      'player': (_user(), false, false),
      'fine admin': (_user(fineAdmin: true), false, true),
      'team leader': (_user(leader: true), true, true),
      'team leader who is also fine admin': (
        _user(leader: true, fineAdmin: true),
        true,
        true
      ),
      'Kopa admin (not on the team as leader)': (
        _user(admin: true),
        true,
        true
      ),
    };

    cases.forEach((role, expected) {
      final (user, manageTeam, manageFines) = expected;
      test(role, () {
        expect(user.canManageTeam, manageTeam, reason: 'canManageTeam');
        expect(user.canManageFines, manageFines, reason: 'canManageFines');
      });
    });
  });

  group('role changes keep the other flags', () {
    test('making a fine admin leader keeps them fine admin', () {
      final updated = _user(fineAdmin: true).withTeamRole(true);
      expect(updated.isTeamOwner, isTrue);
      expect(updated.isFineAdmin, isTrue);
    });

    test('stepping down as leader keeps fine admin and Kopa admin', () {
      final updated =
          _user(leader: true, fineAdmin: true, admin: true).withTeamRole(false);
      expect(updated.isTeamOwner, isFalse);
      expect(updated.isFineAdmin, isTrue);
      expect(updated.isAdmin, isTrue);
    });

    test('the fine admin flag can be changed on its own', () {
      final updated = _user(leader: true).withTeamRole(true, isFineAdmin: true);
      expect(updated.isTeamOwner, isTrue);
      expect(updated.isFineAdmin, isTrue);
    });
  });

  group('roles from the API', () {
    Map<String, dynamic> json(Map<String, dynamic> flags) => {
          'id': 1,
          'name': 'Test',
          'email': 'test@kopa.test',
          'role_id': 2,
          'created_at': '2025-01-01T00:00:00Z',
          'updated_at': '2025-01-01T00:00:00Z',
          ...flags,
        };

    test('a missing fine admin or admin flag means no', () {
      final user = UserDetails.fromJson(json({'is_team_owner': false}));
      expect(user.isFineAdmin, isFalse);
      expect(user.isAdmin, isFalse);
      expect(user.canManageFines, isFalse);
    });

    test('reads every role flag', () {
      final user = UserDetails.fromJson(json({
        'is_team_owner': true,
        'is_fine_admin': true,
        'is_admin': true,
      }));
      expect(user.isTeamOwner, isTrue);
      expect(user.isFineAdmin, isTrue);
      expect(user.isAdmin, isTrue);
    });
  });
}
