import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/navigation/router_refresh_notifier.dart';
import 'package:kopa/pages/forgot_password_page.dart';
import 'package:kopa/pages/landing_page.dart';
import 'package:kopa/pages/login_page.dart';
import 'package:kopa/pages/onboarding_page.dart';
import 'package:kopa/pages/register_page.dart';
import 'package:kopa/pages/reset_password_page.dart';
import 'package:kopa/model/password_reset_request.dart';
import 'package:kopa/repositories/auth_repository.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/theme/app_theme.dart';

/// The start flow with the app's own redirects and a server that only lives
/// in memory. Home, DBU and the like are plain markers.
class StartFlow {
  final server = FakeStartServer();
  late final auth = AuthCubit(
    authRepository: server,
    unregisterPushToken: () async {},
  );
  late final onboarding = OnboardingCubit(FakeOnboardingRepository(server));
  late final GoRouter router;

  Future<void> pump(
    WidgetTester tester, {
    String location = AppRouter.welcome,
    UserDetails? user,
    Locale locale = const Locale('da'),
    double textScale = 1,
    Future<List<MatchDetails>> Function()? loadMatches,
    String? dbuResult,
  }) async {
    FlutterSecureStorage.setMockInitialValues({});
    if (tester.view.physicalSize == const Size(2400, 1800)) {
      tester.view
        ..physicalSize = const Size(390, 844)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    server.user = user;
    if (user != null) auth.updateUser(user);
    final refresh = RouterRefreshNotifier(auth.stream);
    Widget page(BuildContext _, GoRouterState __) => OnboardingPage(
          updatePosition: (position) async {
            server.calls.add('position $position');
            if (server.failPosition) throw Exception('offline');
            return server.user = startUser(
              position: position,
              name: server.user?.name ?? 'Mads Testesen',
            );
          },
          loadMatches: loadMatches ?? () async => const [],
        );
    router = GoRouter(
      initialLocation: location,
      refreshListenable: refresh,
      redirect: (_, state) => AppRouter.redirectPathFor(
        path: state.uri.path,
        authState: auth.state,
        onboardingState: onboarding.state,
      ),
      routes: [
        GoRoute(
            path: AppRouter.welcome, builder: (_, __) => const LandingPage()),
        GoRoute(path: AppRouter.login, builder: (_, __) => const LoginPage()),
        GoRoute(
            path: AppRouter.register, builder: (_, __) => const RegisterPage()),
        GoRoute(
          path: AppRouter.forgotPassword,
          builder: (_, state) =>
              ForgotPasswordPage(initialEmail: state.extra as String? ?? ''),
        ),
        GoRoute(
          path: AppRouter.resetPassword,
          builder: (_, state) =>
              ResetPasswordPage(request: state.extra! as PasswordResetRequest),
        ),
        GoRoute(path: AppRouter.onboarding, builder: page),
        GoRoute(
          path: AppRouter.join,
          builder: (context, state) {
            onboarding.handleDeepLink(
              state.uri.queryParameters['team_token']!,
              teamId: int.tryParse(state.uri.queryParameters['team_id'] ?? ''),
              teamTitle: state.uri.queryParameters['team_title'],
            );
            return AppRouter.joinEntryPageFor(auth.state) is RegisterPage
                ? const RegisterPage()
                : page(context, state);
          },
        ),
        GoRoute(
            path: AppRouter.home,
            builder: (_, __) => const Scaffold(body: Text('HOME'))),
        GoRoute(
          path: AppRouter.dbuWebview,
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(dbuResult),
              child: const Text('DBU'),
            ),
          ),
        ),
      ],
    );
    addTearDown(() async {
      router.dispose();
      refresh.dispose();
      await auth.close();
      await onboarding.close();
    });
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider.value(value: onboarding),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: textScale,
          maxScaleFactor: textScale == 1 ? double.infinity : textScale,
          child: child!,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }
}

UserDetails startUser({
  String name = 'Mads Testesen',
  String? position,
  bool onTeam = false,
  UserOnboardingState? onboardingState,
}) {
  final now = DateTime(2026, 7, 28);
  return UserDetails(
    id: 1,
    name: name,
    email: 'player@example.com',
    isTeamOwner: false,
    roleId: 2,
    position: position,
    createdAt: now,
    updatedAt: now,
    teamDetails: onTeam ? startTeam() : null,
    onboardingState: onboardingState,
  );
}

TeamDetails startTeam() => TeamDetails.fromJson(const {
      'id': 42,
      'title': 'Kopa FC',
      'player_count': 7,
      'created_at': '2026-01-01T12:00:00Z',
      'updated_at': '2026-01-01T12:00:00Z',
    });

/// What the server knows; the tests change it between the steps.
class FakeStartServer implements AuthRepository, PasswordResetRepository {
  /// Everything the app asked the server to do, in order.
  final calls = <String>[];
  UserDetails? user;
  bool acceptLogin = true;
  bool acceptRegistration = true;
  bool failPosition = false;
  bool validInvitation = true;
  bool offline = false;
  Map<String, dynamic>? joinRequest;
  Map<String, dynamic>? createError;
  String? joinToken = 'join-token';
  TeamLogoDesign? logo;
  int? playerCount;
  Map<String, dynamic>? dbuContext;
  List<Map<String, dynamic>> teams = const [
    {
      'id': 42,
      'title': 'Kopa FC',
      'player_count': 7,
      'member_count': 10,
      'leader_name': 'Sofie Holm',
    },
    {
      'id': 43,
      'title': 'Kopa Old Boys',
      'player_count': 11,
      'member_count': 14,
      'leader_name': 'Per Olsen',
    },
  ];

  @override
  Future<UserDetails?> getCurrentUser() async => user;

  @override
  Future<bool> login(String email, String password) async {
    calls.add('login $email');
    // Registering logs in too.
    if (acceptLogin) user ??= startUser(onTeam: true);
    return acceptLogin;
  }

  @override
  Future<void> logout() async {
    calls.add('logout');
    user = null;
  }

  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required int roleId,
  }) async {
    calls.add('register $name $email');
    if (acceptRegistration) user = startUser(name: name);
    return acceptRegistration;
  }

  @override
  Future<void> requestPasswordResetCode(String email) async =>
      calls.add('code $email');

  @override
  Future<bool> verifyPasswordResetCode(String email, String code) async {
    calls.add('verify $code');
    return code == '123456';
  }

  @override
  Future<UserDetails> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    calls.add('reset $code');
    return user = startUser(onTeam: true);
  }
}

class FakeOnboardingRepository extends OnboardingRepository {
  final FakeStartServer server;

  FakeOnboardingRepository(this.server);

  @override
  Future<Map<String, dynamic>> validateToken(String token) async =>
      server.validInvitation
          ? {
              'valid': true,
              'team_id': 42,
              'team_title': 'Kopa FC',
              'player_count': 7,
            }
          : {'valid': false, 'error': 'Invitationen er udløbet'};

  @override
  Future<Map<String, dynamic>> joinTeam(String token) async {
    server.calls.add('join $token');
    server.user = startUser(
      name: server.user!.name,
      position: server.user!.position,
      onTeam: true,
    );
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> searchTeams(String query) async => {
        'teams': [
          for (final team in server.teams)
            if ((team['title'] as String)
                .toLowerCase()
                .contains(query.toLowerCase()))
              team,
        ],
      };

  @override
  Future<Map<String, dynamic>> requestToJoinTeam(int teamId) async {
    server.calls.add('request $teamId');
    server.joinRequest = {
      'id': 12,
      'status': 'pending',
      'team_id': teamId,
      'team_title': 'Kopa FC',
      'leader_name': 'Sofie Holm',
      'player_count': 7,
    };
    return {'success': true, 'join_request': server.joinRequest};
  }

  @override
  Future<Map<String, dynamic>> getCurrentJoinRequest() async => server.offline
      ? {'success': false, 'error': 'Ingen forbindelse'}
      : {'success': true, 'join_request': server.joinRequest};

  @override
  Future<Map<String, dynamic>> cancelJoinRequest(int requestId) async {
    server.calls.add('cancel $requestId');
    server.joinRequest = null;
    return {'success': true};
  }

  @override
  Future<Map<String, dynamic>> createTeam({
    required String title,
    required int playerCount,
    TeamLogoDesign? logoDesign,
    Map<String, dynamic>? dbuContext,
    List<Map<String, dynamic>> standings = const [],
  }) async {
    server.calls.add('create $title');
    final error = server.createError;
    if (error != null) return error;
    server
      ..logo = logoDesign
      ..playerCount = playerCount
      ..dbuContext = dbuContext;
    return {
      'success': true,
      'team': {'id': 42, 'title': title},
    };
  }

  @override
  Future<Map<String, dynamic>> getJoinToken(int teamId) async {
    server.calls.add('token $teamId');
    final token = server.joinToken;
    return token == null ? {'error': 'Ingen link'} : {'token': token};
  }

  @override
  Future<Map<String, dynamic>> updateTeamLogo({
    required int teamId,
    required TeamLogoDesign logoDesign,
  }) async {
    server.calls.add('logo $teamId');
    server.logo = logoDesign;
    return {'success': true};
  }
}
