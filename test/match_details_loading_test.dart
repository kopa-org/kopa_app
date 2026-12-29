import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_page_scaffold.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/page/match/post_match_details_page.dart';
import 'package:kopa/repositories/auth_repository.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  const header = ValueKey('match-page-header');
  const teamSection = ValueKey('match-team-section');

  for (final (platform, variant) in [
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS])
      for (final variant in ['pending', 'attending', 'declined', 'training'])
        (platform, variant),
  ]) {
    testWidgets('$platform $variant stays in place while it loads',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      final user = _user();
      final auth = _AuthenticatedCubit(user);
      addTearDown(auth.close);
      final matchResponse = Completer<MatchDetails>();
      final squadResponse = Completer<List<UserDetails>>();
      var matchStarted = false;
      var squadStarted = false;

      await tester.pumpWidget(_app(
        auth: auth,
        platform: platform,
        home: MatchDetailsPage(
          matchId: 42,
          initialMatch: _match(variant, location: 'Home stadium'),
          showBottomNavigationBar: false,
          loadMatch: (id) {
            expect(id, 42);
            matchStarted = true;
            return matchResponse.future;
          },
          loadSquad: () {
            squadStarted = true;
            return squadResponse.future;
          },
        ),
      ));
      await tester.pump(const Duration(seconds: 1));
      // Both requests must start before either response is available.
      expect(matchStarted, isTrue);
      expect(squadStarted, isTrue);
      expect(find.text('Home stadium'), findsOneWidget);
      expect(find.byKey(const ValueKey('match-team-count')), findsNothing);

      final headerRect = tester.getRect(find.byKey(header));
      final teamTop = tester.getTopLeft(find.byKey(teamSection));
      expect(
        tester.widget<ColoredBox>(find.byKey(header)).color,
        variant == 'training'
            ? AppColors.light.trainingSurface
            : AppColors.light.matchSurface,
      );

      matchResponse.complete(_match(variant, location: 'Fetched stadium'));
      await tester.pump(const Duration(seconds: 1));
      squadResponse.complete([user]);
      await tester.pumpAndSettle();

      expect(find.text('Fetched stadium'), findsOneWidget);
      expect(tester.getRect(find.byKey(header)), headerRect);
      expect(tester.getTopLeft(find.byKey(teamSection)), teamTop);
      expect(find.byKey(const ValueKey('match-team-count')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('ready details appear immediately without a fixed delay',
      (tester) async {
    final user = _user();
    final auth = _AuthenticatedCubit(user);
    addTearDown(auth.close);
    await tester.pumpWidget(_app(
      auth: auth,
      home: MatchDetailsPage(
        matchId: 42,
        initialMatch: _match('pending', location: 'Home stadium'),
        showBottomNavigationBar: false,
        loadMatch: (_) async => _match('pending', location: 'Fetched stadium'),
        loadSquad: () async => [user],
      ),
    ));
    await tester.pump();
    expect(find.text('Fetched stadium'), findsOneWidget);
    expect(find.byKey(const ValueKey('match-team-count')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed load can be tried again', (tester) async {
    final user = _user();
    final auth = _AuthenticatedCubit(user);
    addTearDown(auth.close);
    var isOffline = true;
    await tester.pumpWidget(_app(
      auth: auth,
      home: MatchDetailsPage(
        matchId: 42,
        showBottomNavigationBar: false,
        loadMatch: (_) async => isOffline
            ? throw Exception('offline')
            : _match('pending', location: 'Fetched stadium'),
        loadSquad: () async => [user],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byKey(header), findsNothing);
    isOffline = false;
    await tester.tap(find.text('Prøv igen'));
    await tester.pumpAndSettle();
    expect(find.text('Fetched stadium'), findsOneWidget);
  });

  testWidgets('opened from the sign-ups, the page starts at the team',
      (tester) async {
    final user = _user();
    final auth = _AuthenticatedCubit(user);
    addTearDown(auth.close);
    await tester.pumpWidget(_app(
      auth: auth,
      home: MatchDetailsPage(
        matchId: 42,
        showBottomNavigationBar: false,
        opensAtTeam: true,
        loadMatch: (_) async => _match('pending', location: 'Stadium'),
        loadSquad: () async => [user],
      ),
    ));
    await tester.pumpAndSettle();
    // Right below the small header.
    expect(
      tester.getTopLeft(find.byKey(teamSection)).dy,
      closeTo(tester.getRect(find.byKey(header)).bottom, 1),
    );
  });

  testWidgets('the header shrinks to the badges and the time', (tester) async {
    final user = _user();
    final auth = _AuthenticatedCubit(user);
    addTearDown(auth.close);
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(
      auth: auth,
      home: MatchPageScaffold(
        match: _match('pending', location: 'Stadium'),
        center: const Text('2-1'),
        collapsedCenter: const Text('small'),
        controller: controller,
        onRefresh: () async {},
        children: const [SizedBox(height: 2000)],
      ),
    ));
    await tester.pumpAndSettle();
    double opacityOf(String text) => tester
        .widget<Opacity>(find
            .ancestor(of: find.text(text), matching: find.byType(Opacity))
            .first)
        .opacity;
    expect(opacityOf('2-1'), 1);
    expect(opacityOf('small'), 0);
    controller.jumpTo(600);
    await tester.pumpAndSettle();
    expect(opacityOf('2-1'), 0);
    expect(opacityOf('small'), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a match with a result opens as a played match', (tester) async {
    final user = _user(isTeamOwner: false);
    final auth = _AuthenticatedCubit(user);
    addTearDown(auth.close);
    await tester.pumpWidget(_app(
      auth: auth,
      home: MatchDetailsPage(
        matchId: 42,
        showBottomNavigationBar: false,
        loadMatch: (_) async => _match('scored', location: 'Stadium'),
        loadSquad: () async => [user],
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(PostMatchDetailsPage), findsOneWidget);

    // Everybody on the team can correct the result and the line-up.
    await tester.tap(find.byKey(const ValueKey('match-actions-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Rediger kampresultat'), findsOneWidget);
    expect(
        find.byKey(const ValueKey('match-edit-lineup-action')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Widget _app({
  required AuthCubit auth,
  required Widget home,
  TargetPlatform platform = TargetPlatform.android,
}) =>
    BlocProvider<AuthCubit>.value(
      value: auth,
      child: MaterialApp(
        theme: AppTheme.lightTheme.copyWith(platform: platform),
        locale: const Locale('da'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

MatchDetails _match(String variant, {required String location}) {
  final date = DateTime.now().add(const Duration(days: 1));
  return MatchDetails(
    id: 42,
    type: variant == 'training'
        ? MatchDetails.trainingType
        : MatchDetails.matchType,
    homeTeam: 'Kopa IF',
    awayTeam: 'Fremad',
    date: date,
    location: location,
    createdAt: date,
    updatedAt: date,
    isCurrentUserAttending: switch (variant) {
      'attending' => true,
      'declined' => false,
      _ => null,
    },
    homeTeamScore: variant == 'scored' ? 2 : null,
    awayTeamScore: variant == 'scored' ? 1 : null,
  );
}

UserDetails _user({bool isTeamOwner = true}) {
  final date = DateTime.now();
  return UserDetails(
    id: 1,
    name: 'Test owner',
    email: 'test@example.com',
    isTeamOwner: isTeamOwner,
    roleId: isTeamOwner ? 1 : 2,
    createdAt: date,
    updatedAt: date,
    teamDetails: null,
  );
}

class _AuthenticatedCubit extends AuthCubit {
  _AuthenticatedCubit(UserDetails user)
      : super(authRepository: _UnusedAuthRepository()) {
    emit(AuthState(status: AuthStatus.authenticated, user: user));
  }
}

class _UnusedAuthRepository implements AuthRepository {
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
