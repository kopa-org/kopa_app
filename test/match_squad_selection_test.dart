import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_rsvp_card.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/repositories/auth_repository.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  test('squad selection has no waitlist, even with a signup limit', () {
    final match = _match(maxSignups: 5);
    expect(match.usesSquadSelection, isTrue);
    expect(match.usesTeamLeaderSelection, isFalse);
    expect(match.usesWaitlist, isFalse);
  });

  testWidgets('an available player can only withdraw', (tester) async {
    var withdrawn = 0;
    await tester.pumpWidget(_wrap(Scaffold(
      body: MatchRsvpCard(
        status: MatchRsvpStatus.available,
        coachPicks: true,
        isSaving: false,
        onAccept: () {},
        onDecline: () => withdrawn++,
      ),
    )));

    expect(find.text('Du er til rådighed'), findsOneWidget);
    expect(find.byKey(const ValueKey('match-rsvp-accept')), findsNothing);
    await tester.tap(find.text('Meld afbud'));
    expect(withdrawn, 1);
  });

  testWidgets('saving disables withdrawing', (tester) async {
    var withdrawn = 0;
    await tester.pumpWidget(_wrap(Scaffold(
      body: MatchRsvpCard(
        status: MatchRsvpStatus.available,
        coachPicks: true,
        isSaving: true,
        onAccept: () {},
        onDecline: () => withdrawn++,
      ),
    )));
    await tester.tap(find.byKey(const ValueKey('match-rsvp-decline')));
    expect(withdrawn, 0);
  });

  testWidgets('a picked player is shown as selected', (tester) async {
    await tester.pumpWidget(_wrap(Scaffold(
      body: MatchRsvpCard(
        status: MatchRsvpStatus.attending,
        coachPicks: true,
        isSaving: false,
        onAccept: () {},
        onDecline: () {},
      ),
    )));
    expect(find.text('Du er udtaget'), findsOneWidget);
  });

  for (final (mode, selected, lineupVisible, expected) in [
    ('first_come_first_served', null, false, MatchRsvpStatus.attending),
    ('team_leader_selection', null, false, MatchRsvpStatus.awaitingSelection),
    ('team_leader_selection', true, false, MatchRsvpStatus.attending),
    // Taken out of the team after being selected.
    ('team_leader_selection', false, false, MatchRsvpStatus.notSelected),
    ('squad_selection', true, false, MatchRsvpStatus.attending),
    ('squad_selection', null, false, MatchRsvpStatus.available),
    ('squad_selection', false, false, MatchRsvpStatus.available),
    ('squad_selection', false, true, MatchRsvpStatus.notSelected),
  ]) {
    test('$mode, selected=$selected, lineup=$lineupVisible is $expected', () {
      final match = _match(
        mode: mode,
        lineupVisible: lineupVisible,
        currentUserAttending: true,
        currentUserSelected: selected,
      );
      expect(matchRsvpStatusFor(match, 1), expected);
    });
  }

  for (final leader in [true, false]) {
    testWidgets('left out is not listed as selected: leader=$leader',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(700, 1400);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final user = _user(1, 'Leader', owner: leader);
      final auth = _Auth(user);
      addTearDown(auth.close);
      await tester.pumpWidget(_wrap(
        auth: auth,
        MatchDetailsPage(
          matchId: 42,
          showBottomNavigationBar: false,
          loadMatch: (_) async => _match(
            mode: 'team_leader_selection',
            attendance: [
              _attendance(2, 'Picked', attending: true, selected: true),
              _attendance(3, 'Dropped', attending: true, selected: false),
              _attendance(4, 'Waiting', attending: true),
            ],
          ),
          loadSquad: () async => [user],
        ),
      ));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('match-details-segment-attendance')));
      await tester.pumpAndSettle();

      expect(find.text('Udtaget (1)'), findsOneWidget);
      expect(find.text('Til rådighed (1)'), findsOneWidget);
      expect(find.text('Ikke udtaget (1)'), findsOneWidget);
      expect(find.text('Picked'), findsOneWidget);
      expect(find.text('Dropped'), findsNothing);
      // Only leaders change who is selected.
      expect(find.byKey(const ValueKey('attendance-unselect-2')),
          leader ? findsOneWidget : findsNothing);
      await tester.tap(find.text('Ikke udtaget (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Dropped'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a coach who does not play cannot be picked or asked',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 1400);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final coach = _user(1, 'Coach', owner: true, playsMatches: false);
    final auth = _Auth(coach);
    addTearDown(auth.close);

    await tester.pumpWidget(_wrap(
      auth: auth,
      MatchDetailsPage(
        matchId: 42,
        showBottomNavigationBar: false,
        loadMatch: (_) async => _match(),
        loadSquad: () async => [
          coach,
          _user(2, 'Picked'),
          _user(3, 'Withdrawn'),
          _user(4, 'Free'),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    // The coach is not asked whether they can come.
    expect(find.byType(MatchRsvpCard), findsNothing);

    await tester
        .tap(find.byKey(const ValueKey('match-details-segment-attendance')));
    await tester.pumpAndSettle();

    // Only the free player is left to pick: the coach is not available.
    expect(find.text('Til rådighed (1)'), findsOneWidget);
    await tester.tap(find.text('Til rådighed (1)'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('squad-pick-4')), findsOneWidget);
    expect(find.byKey(const ValueKey('squad-pick-1')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final leader in [true, false]) {
    testWidgets(
        '${leader ? 'leader picks from' : 'player sees'} the whole squad',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1400);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final user = _user(1, 'Leader', owner: leader);
      final auth = _Auth(user);
      addTearDown(auth.close);

      await tester.pumpWidget(_wrap(
        auth: auth,
        MatchDetailsPage(
          matchId: 42,
          showBottomNavigationBar: false,
          loadMatch: (_) async => _match(),
          loadSquad: () async => [
            user,
            _user(2, 'Picked'),
            _user(3, 'Withdrawn'),
            _user(4, 'Free'),
          ],
        ),
      ));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('match-details-segment-attendance')));
      await tester.pumpAndSettle();

      if (leader) {
        // Picked, available (never signed up) and withdrawn players.
        expect(find.text('Udtaget (1)'), findsOneWidget);
        expect(find.text('Til rådighed (2)'), findsOneWidget);
        expect(find.text('Frameldt (1)'), findsOneWidget);
        expect(find.byKey(const ValueKey('squad-unpick-2')), findsOneWidget);

        await tester.tap(find.text('Til rådighed (2)'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('squad-pick-4')), findsOneWidget);
        expect(find.byKey(const ValueKey('squad-pick-1')), findsOneWidget);
        // Withdrawn players cannot be picked.
        expect(find.byKey(const ValueKey('squad-pick-3')), findsNothing);
      } else {
        // Picks stay hidden until the lineup is shown, and only leaders pick.
        expect(find.textContaining('Udtaget ('), findsNothing);
        expect(find.text('Til rådighed (3)'), findsOneWidget);
        expect(find.byKey(const ValueKey('squad-pick-4')), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Widget _wrap(Widget home, {AuthCubit? auth}) {
  final app = MaterialApp(
    theme: AppTheme.lightTheme,
    locale: const Locale('da'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );
  return auth == null
      ? app
      : BlocProvider<AuthCubit>.value(value: auth, child: app);
}

Map<String, dynamic> _attendance(int userId, String name,
        {required bool attending, bool? selected}) =>
    {
      'id': userId,
      'user_details': {
        'id': userId,
        'name': name,
        'email': '$name@example.com',
        'is_team_owner': false,
        'role_id': 2,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      },
      'is_attending': attending,
      'is_selected': selected,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    };

MatchDetails _match({
  int? maxSignups,
  String mode = 'squad_selection',
  bool lineupVisible = false,
  bool? currentUserAttending,
  bool? currentUserSelected,
  List<Map<String, dynamic>>? attendance,
}) {
  final date = DateTime.now().add(const Duration(days: 3)).toUtc();
  return MatchDetails.fromJson({
    'id': 42,
    'type': 'MATCH',
    'team_id': 1,
    'home_team': 'Kopa IF',
    'away_team': 'Fremad',
    'date': date.toIso8601String(),
    'location': 'Stadium',
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-01T00:00:00Z',
    'rsvp_selection_mode': mode,
    'lineup_visible': lineupVisible,
    'is_current_user_attending': currentUserAttending,
    'is_current_user_selected': currentUserSelected,
    'max_signups': maxSignups,
    'attendance_details_list': attendance ??
        [
          _attendance(2, 'Picked', attending: true, selected: true),
          _attendance(3, 'Withdrawn', attending: false),
        ],
  });
}

UserDetails _user(
  int id,
  String name, {
  bool owner = false,
  bool playsMatches = true,
}) =>
    UserDetails(
      id: id,
      name: name,
      email: '$name@example.com',
      isTeamOwner: owner,
      playsMatches: playsMatches,
      roleId: 2,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      teamDetails: null,
    );

class _Auth extends AuthCubit {
  _Auth(UserDetails user) : super(authRepository: _NoAuth()) {
    emit(AuthState(status: AuthStatus.authenticated, user: user));
  }
}

class _NoAuth implements AuthRepository {
  @override
  Future<UserDetails?> getCurrentUser() async => null;
  @override
  Future<bool> login(String email, String password) async => false;
  @override
  Future<void> logout() async {}
  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required int roleId,
  }) async =>
      false;
}
