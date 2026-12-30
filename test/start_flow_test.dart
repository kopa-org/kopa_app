import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/adaptive/kopa_loader.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/pages/login_page.dart';
import 'package:kopa/pages/onboarding_page.dart';
import 'package:kopa/pages/start/start_controls.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/theme/app_colors.dart';

import 'start_flow_harness.dart';

const _invitation =
    '${AppRouter.join}?team_token=abc&team_id=42&team_title=Kopa+FC';

Finder _key(String key) => find.byKey(ValueKey(key));
final _back = _key('start-back');

extension on WidgetTester {
  Future<void> tapOn(Finder finder) async {
    await ensureVisible(finder);
    await tap(finder);
    await pumpAndSettle();
  }

  Future<void> type(String field, String text) async {
    await enterText(
      find.descendant(of: _key(field), matching: find.byType(TextField)),
      text,
    );
    await pumpAndSettle();
  }

  bool isEnabled(String label) =>
      widget<StartButton>(find.widgetWithText(StartButton, label)).onPressed !=
      null;

  StartShirt get shirt => widget<StartStage>(find.byType(StartStage)).shirt;

  /// Finds the team called [name] and waits until the pitch shows.
  Future<void> pickTeam(String name) async {
    await tapOn(_key('onboarding-join-team'));
    await type('onboarding-team-search', 'kopa');
    await tapOn(find.text(name));
    await pump(const Duration(milliseconds: 1200));
    await pumpAndSettle();
  }

  Future<void> createTeamUpToPosition() async {
    await tapOn(_key('onboarding-create-team'));
    await type('onboarding-team-name', 'Skjold 7');
    await tapOn(find.text('Fortsæt'));
    await tapOn(find.text('Fortsæt'));
    await tapOn(_key('position-cm'));
  }

  Future<void> nextCheck() async {
    await pump(OnboardingPage.checkEvery);
    await pumpAndSettle();
  }
}

MatchDetails _match(DateTime date, {DateTime? meeting, String? away}) {
  final now = DateTime(2026);
  return MatchDetails.fromJson({
    'id': 1,
    'home_team': 'Kopa FC',
    'away_team': away ?? 'B.93',
    'date': date.toUtc().toIso8601String(),
    'meeting_time': meeting?.toIso8601String(),
    'location': '',
    'type': 'match',
    'created_at': now.toUtc().toIso8601String(),
    'updated_at': now.toUtc().toIso8601String(),
  });
}

void main() {
  group('new account', () {
    testWidgets('name, login and choice follow each other', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester);
      await tester.tapOn(find.text('Opret konto'));

      expect(find.text('Hvad hedder du?'), findsOneWidget);
      expect(tester.isEnabled('Fortsæt'), isFalse);
      await tester.type('register-name', 'Mads Testesen');
      expect(tester.shirt.name, 'Mads Testesen');
      await tester.tapOn(find.text('Fortsæt'));

      expect(find.text('Hej Mads. Lav dit login'), findsOneWidget);
      await tester.type('register-email', 'mads');
      await tester.type('register-password', 'hemmelig');
      expect(tester.isEnabled('Opret konto'), isFalse);
      await tester.type('register-email', 'mads@eksempel.dk');
      await tester.type('register-password', '12345');
      expect(tester.isEnabled('Opret konto'), isFalse);
      await tester.type('register-password', '123456');
      await tester.tapOn(find.text('Opret konto'));

      expect(flow.server.calls,
          contains('register Mads Testesen mads@eksempel.dk'));
      expect(find.text('Har du allerede et hold?'), findsOneWidget);
    });

    testWidgets('keeps keyboard types and autofill', (tester) async {
      await StartFlow().pump(tester, location: AppRouter.register);
      TextField field(String key) => tester.widget(
          find.descendant(of: _key(key), matching: find.byType(TextField)));

      expect(field('register-name').autofillHints, [AutofillHints.name]);
      expect(
          field('register-name').textCapitalization, TextCapitalization.words);
      await tester.type('register-name', 'Mads');
      await tester.tapOn(find.text('Fortsæt'));
      expect(field('register-email').keyboardType, TextInputType.emailAddress);
      expect(field('register-email').autofillHints,
          [AutofillHints.username, AutofillHints.email]);
      expect(field('register-password').autofillHints,
          [AutofillHints.newPassword]);
      expect(field('register-password').obscureText, isTrue);
      await tester.tapOn(find.byTooltip('Vis adgangskode'));
      expect(field('register-password').obscureText, isFalse);
    });

    testWidgets('a refused account stays on the step with a message',
        (tester) async {
      final flow = StartFlow();
      flow.server.acceptRegistration = false;
      await flow.pump(tester, location: AppRouter.register);
      await tester.type('register-name', 'Mads');
      await tester.tapOn(find.text('Fortsæt'));
      await tester.type('register-email', 'mads@eksempel.dk');
      await tester.type('register-password', '123456');
      await tester.tap(find.text('Opret konto'));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.textContaining('Registrering'), findsOneWidget);
      expect(find.text('Hej Mads. Lav dit login'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('back goes account, name, welcome and keeps what was typed',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(tester);
      await tester.tapOn(find.text('Opret konto'));
      await tester.type('register-name', 'Mads');
      await tester.tapOn(find.text('Fortsæt'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Hvad hedder du?'), findsOneWidget);
      expect(find.text('Mads'), findsOneWidget);
      await tester.tapOn(_back);
      expect(find.text('Saml dit hold\nét sted'), findsOneWidget);
    });
  });

  group('login', () {
    testWidgets('a wrong password is said under the field until typing',
        (tester) async {
      final flow = StartFlow();
      flow.server.acceptLogin = false;
      await flow.pump(tester, location: AppRouter.login);
      expect(_back, findsNothing);
      await tester.type('login-email', 'mads@eksempel.dk');
      await tester.type('login-password', 'forkert');
      await tester.tapOn(find.text('Log ind'));
      expect(find.text('Forkert e-mail eller adgangskode'), findsOneWidget);
      await tester.type('login-password', 'forkert2');
      expect(find.text('Forkert e-mail eller adgangskode'), findsNothing);

      flow.server.acceptLogin = true;
      await tester.tapOn(find.text('Log ind'));
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('empty fields are asked for without a request', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester, location: AppRouter.login);
      await tester.tapOn(find.text('Log ind'));
      expect(flow.server.calls, isEmpty);
      expect(tester.takeException(), isNull);
      expect(find.text('Velkommen tilbage'), findsOneWidget);
    });

    testWidgets('a forgotten password is reset with a code', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester, location: AppRouter.login);
      await tester.type('login-email', 'mads@eksempel.dk');
      await tester.tapOn(find.text('Glemt adgangskode?'));
      expect(find.text('mads@eksempel.dk'), findsOneWidget);
      await tester.tapOn(find.text('Send kode'));
      await tester.type('forgot-code', '123');
      await tester.tapOn(find.text('Bekræft kode'));
      expect(find.text('Koden skal være 6 cifre.'), findsOneWidget);
      await tester.type('forgot-code', '123456');
      await tester.tapOn(find.text('Bekræft kode'));

      expect(find.text('Vælg en ny adgangskode'), findsOneWidget);
      await tester.type('reset-password', 'kort');
      await tester.type('reset-password-again', 'andet');
      await tester.tapOn(find.text('Gem adgangskode'));
      expect(
          find.text('Adgangskoden skal være mindst 8 tegn.'), findsOneWidget);
      expect(find.text('Adgangskoderne er ikke ens.'), findsOneWidget);
      await tester.type('reset-password', 'langnok1');
      await tester.type('reset-password-again', 'langnok1');
      await tester.tapOn(find.text('Gem adgangskode'));
      expect(flow.server.calls,
          ['code mads@eksempel.dk', 'verify 123456', 'reset 123456']);
      expect(find.text('HOME'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });
  });

  group('invitation link', () {
    testWidgets('from the welcome to the team', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester, location: _invitation);
      expect(find.text('Kopa FC har en plads til dig'), findsOneWidget);
      await tester.tapOn(find.text('Tag pladsen'));
      await tester.type('register-name', 'Mads Testesen');
      await tester.tapOn(find.text('Fortsæt'));
      await tester.type('register-email', 'mads@eksempel.dk');
      await tester.type('register-password', '123456');
      await tester.tapOn(find.text('Opret konto'));

      // Straight to the position, in the team's own format.
      expect(find.text('Hvor spiller du?'), findsOneWidget);
      expect(_key('position-hm'), findsNothing);
      expect(tester.isEnabled('Gå ind på holdet'), isFalse);
      await tester.tapOn(_key('position-st'));
      expect(find.text('Angriber'), findsOneWidget);
      expect(tester.shirt.position, 'striker');
      await tester.tapOn(find.text('Gå ind på holdet'));

      expect(flow.server.calls.skip(2), ['position striker', 'join abc']);
      expect(find.text('Velkommen på holdet, Mads'), findsOneWidget);
      await tester.tapOn(find.text('Gå til holdet'));
      expect(find.text('HOME'), findsOneWidget);
      expect(flow.onboarding.state, OnboardingState());
    });

    testWidgets('a player with an account logs in and goes to the position',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(tester, location: _invitation);
      flow.server.user = startUser();
      await tester.tapOn(find.text('Jeg har allerede en konto'));
      await tester.type('login-email', 'mads@eksempel.dk');
      await tester.type('login-password', '123456');
      await tester.tapOn(find.text('Log ind'));
      expect(find.text('Hvor spiller du?'), findsOneWidget);
      expect(find.text('Gå ind på holdet'), findsOneWidget);
    });

    testWidgets('an expired link says so and still makes an account',
        (tester) async {
      final flow = StartFlow();
      flow.server.validInvitation = false;
      await flow.pump(tester, location: _invitation);
      expect(find.text('Hvad hedder du?'), findsOneWidget);
      expect(find.text('Tag pladsen'), findsNothing);
    });

    testWidgets('known name and email are filled in', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester, location: AppRouter.register);
      await flow.onboarding.handleDeepLink(
        'abc',
        email: 'mads@eksempel.dk',
        name: 'Mads Testesen',
      );
      await tester.pumpAndSettle();
      await tester.tapOn(find.text('Tag pladsen'));
      expect(find.text('Mads Testesen'), findsOneWidget);
      await tester.tapOn(find.text('Fortsæt'));
      expect(find.text('mads@eksempel.dk'), findsOneWidget);
    });

    testWidgets('a link that arrives late leaves the choice', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      expect(find.text('Har du allerede et hold?'), findsOneWidget);
      await flow.onboarding.handleDeepLink('abc');
      await tester.pumpAndSettle();
      expect(find.text('Hvor spiller du?'), findsOneWidget);
    });
  });

  group('joining', () {
    for (final (team, elevenAside) in [
      ('Kopa FC', false),
      ('Kopa Old Boys', true),
    ]) {
      testWidgets('$team gives its own format on the pitch', (tester) async {
        final flow = StartFlow();
        await flow.pump(tester,
            location: AppRouter.onboarding, user: startUser());
        await tester.pickTeam(team);
        expect(
            _key('position-hm'), elevenAside ? findsOneWidget : findsNothing);
        expect(_key('onboarding-formation-toggle'), findsNothing);
        expect(tester.isEnabled('Send anmodning'), isFalse);
        expect(flow.server.calls, isEmpty);
      });
    }

    testWidgets('no hit says what to do', (tester) async {
      await StartFlow()
          .pump(tester, location: AppRouter.onboarding, user: startUser());
      await tester.tapOn(_key('onboarding-join-team'));
      await tester.type('onboarding-team-search', 'x');
      expect(find.textContaining('Vi fandt ikke holdet'), findsNothing);
      await tester.type('onboarding-team-search', 'xyz');
      expect(find.textContaining('Vi fandt ikke holdet'), findsOneWidget);
    });

    testWidgets('the approval is seen while waiting', (tester) async {
      final flow = StartFlow();
      await flow.pump(
        tester,
        location: AppRouter.onboarding,
        user: startUser(),
        loadMatches: () async => [
          _match(DateTime.now().subtract(const Duration(days: 2)), away: 'Før'),
          _match(DateTime.now().add(const Duration(days: 30)), away: 'Senere'),
          _match(DateTime.now().add(const Duration(days: 20)), away: 'Næste'),
        ],
      );
      await tester.pickTeam('Kopa FC');
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Send anmodning'));
      expect(flow.server.calls, ['position midfield', 'request 42']);
      expect(find.text('Du er næsten på holdet'), findsOneWidget);
      expect(find.textContaining('Sofie fra Kopa FC'), findsOneWidget);
      await tester.nextCheck();
      expect(find.text('Du er næsten på holdet'), findsOneWidget);

      flow.server
        ..joinRequest = null
        ..user = startUser(position: 'midfield', onTeam: true);
      await tester.nextCheck();
      expect(find.text('Velkommen på holdet, Mads'), findsOneWidget);
      expect(find.textContaining('mod Næste. Kampstart kl.'), findsOneWidget);
      await tester.tapOn(find.text('Gå til holdet'));
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('an approval before the first check is seen too',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.pickTeam('Kopa FC');
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Send anmodning'));
      flow.server
        ..joinRequest = null
        ..user = startUser(position: 'midfield', onTeam: true);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Velkommen på holdet, Mads'), findsOneWidget);
    });

    testWidgets('a no leads back to the search', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.pickTeam('Kopa FC');
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Send anmodning'));
      flow.server.joinRequest = null;
      await tester.pump(OnboardingPage.checkEvery);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Find dit hold'), findsOneWidget);
      expect(find.textContaining('blev ikke godkendt'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('no connection keeps waiting', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.pickTeam('Kopa FC');
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Send anmodning'));
      flow.server
        ..joinRequest = null
        ..offline = true;
      await tester.nextCheck();
      expect(find.text('Du er næsten på holdet'), findsOneWidget);
    });

    testWidgets('the request can be undone', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.pickTeam('Kopa FC');
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Send anmodning'));
      await tester.tapOn(find.text('Fortryd anmodning'));
      expect(flow.server.calls.last, 'cancel 12');
      expect(find.text('Find dit hold'), findsOneWidget);
      expect(tester.shirt.team, isNull);
      expect(flow.onboarding.state.teamId, isNull);
    });

    testWidgets('a waiting request is restored after a restart',
        (tester) async {
      final flow = StartFlow();
      flow.server.joinRequest = {
        'id': 12,
        'status': 'pending',
        'team_id': 42,
        'team_title': 'Kopa FC',
        'leader_name': 'Sofie Holm',
      };
      await flow.pump(
        tester,
        location: AppRouter.home,
        user: startUser(
          onboardingState: const UserOnboardingState(
            status: 'waiting_approval',
            joinRequest: UserPendingJoinRequest(
              id: 12,
              status: 'pending',
              teamId: 42,
              teamTitle: 'Kopa FC',
              leaderName: 'Sofie Holm',
            ),
          ),
        ),
      );
      expect(find.textContaining('Sofie fra Kopa FC'), findsOneWidget);
      expect(flow.onboarding.state.pendingJoinRequestId, 12);
      expect(tester.isEnabled('Fortryd anmodning'), isTrue);
    });
  });

  group('creating', () {
    testWidgets('team, badge and position before the team is made',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.tapOn(_key('onboarding-create-team'));
      expect(tester.isEnabled('Fortsæt'), isFalse);
      await tester.type('onboarding-team-name', 'Skjold 7');
      await tester.tapOn(_key('onboarding-formation-option-7-mand'));
      await tester.tapOn(find.text('Fortsæt'));

      expect(find.text('Giv holdet et mærke'), findsOneWidget);
      await tester.tapOn(_key('onboarding-logo-color-#B51B10'));
      await tester.tapOn(_key('onboarding-logo-shape-shield'));
      await tester.tapOn(_key('onboarding-logo-pattern-horizontalSplit'));
      expect(tester.shirt.teamDesign?.shape, TeamLogoShape.shield);
      await tester.tapOn(find.text('Fortsæt'));
      expect(_key('position-hm'), findsNothing);
      await tester.tapOn(_key('position-mv'));
      expect(flow.server.calls, isEmpty);
      await tester.tapOn(find.text('Opret holdet'));

      expect(flow.server.calls,
          ['position goalkeeper', 'create Skjold 7', 'token 42']);
      expect(flow.server.playerCount, 7);
      expect(flow.server.logo?.color, AppColors.light.teamLogoPalette[2]);
      expect(flow.server.logo?.shape, TeamLogoShape.shield);
      expect(flow.server.logo?.pattern, TeamLogoPattern.horizontalSplit);
      expect(find.text('Din trøje hænger klar'), findsOneWidget);
      expect(find.textContaining('Skjold 7'), findsOneWidget);
      expect(find.text('Del link'), findsOneWidget);

      flow.server.user = startUser(position: 'goalkeeper', onTeam: true);
      await tester.tapOn(find.text('Fortsæt til Kopa'));
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('a missing link is fetched again without a second team',
        (tester) async {
      final flow = StartFlow();
      flow.server.joinToken = null;
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.createTeamUpToPosition();
      await tester.tap(find.text('Opret holdet'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Hvor spiller du?'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));

      flow.server.joinToken = 'join-token';
      await tester.tapOn(find.text('Opret holdet'));
      expect(find.text('Din trøje hænger klar'), findsOneWidget);
      expect(flow.server.calls.where((call) => call.startsWith('create')),
          hasLength(1));
      expect(flow.server.calls, contains('logo 42'));
    });

    testWidgets('an unsaved position creates nothing', (tester) async {
      final flow = StartFlow();
      flow.server.failPosition = true;
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.createTeamUpToPosition();
      await tester.tapOn(find.text('Opret holdet'));
      expect(flow.server.calls, ['position midfield']);
      expect(find.text('Hvor spiller du?'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('DBU fills in the name and goes along to the server',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(
        tester,
        location: AppRouter.onboarding,
        user: startUser(),
        dbuResult: '{"clubName":"Vanløse IF","dbuTeamId":"7","dbuPoolId":"8"}',
      );
      await tester.tapOn(_key('onboarding-create-team'));
      await tester.tapOn(_key('onboarding-dbu'));
      await tester.tapOn(find.text('DBU'));
      expect(find.text('Vanløse IF'), findsOneWidget);
      expect(find.text('DBU forbundet'), findsOneWidget);
      await tester.tapOn(find.text('Fortsæt'));
      await tester.tapOn(find.text('Fortsæt'));
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.text('Opret holdet'));
      expect(flow.server.calls, contains('create Vanløse IF'));
      expect(flow.server.dbuContext?['dbuTeamId'], '7');
    });

    testWidgets('back walks through the steps and then logs out',
        (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      await tester.createTeamUpToPosition();
      for (final title in [
        'Giv holdet et mærke',
        'Hvad hedder holdet?',
        'Har du allerede et hold?',
      ]) {
        await tester.tapOn(_back);
        expect(find.text(title), findsOneWidget);
      }
      await tester.tapOn(_back);
      expect(flow.server.calls, ['logout']);
      expect(find.text('Velkommen tilbage'), findsOneWidget);
    });
  });

  for (final stage in ['waiting', 'invited']) {
    testWidgets('system back leaves the flow from $stage', (tester) async {
      final flow = StartFlow();
      await flow.pump(tester,
          location: AppRouter.onboarding, user: startUser());
      if (stage == 'waiting') {
        await tester.pickTeam('Kopa FC');
        await tester.tapOn(_key('position-cm'));
        await tester.tapOn(find.text('Send anmodning'));
      } else {
        await flow.onboarding.handleDeepLink('abc');
        await tester.pumpAndSettle();
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(flow.server.calls.last, 'logout');
      expect(find.text('Velkommen tilbage'), findsOneWidget);
      expect(flow.onboarding.state, OnboardingState());
    });
  }

  testWidgets('a working button shows the loader and cannot be pressed twice',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: StartButton(label: 'Send', loading: true, onPressed: () {}),
    ));
    expect(find.byType(KopaLoader), findsOneWidget);
    expect(find.text('Send'), findsNothing);
    expect(find.bySemanticsLabel('Send'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  for (final locale in const [Locale('da'), Locale('en')]) {
    testWidgets('large text on a small phone never overflows: $locale',
        (tester) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final flow = StartFlow();
      await flow.pump(tester, locale: locale, textScale: 2);
      expect(tester.takeException(), isNull);
      flow.router.go(AppRouter.login);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      flow.auth.updateUser(startUser());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tapOn(_key('onboarding-create-team'));
      await tester.type('onboarding-team-name', 'Skjold 7');
      for (var step = 0; step < 2; step++) {
        await tester.tapOn(find.byType(StartButton));
        expect(tester.takeException(), isNull);
      }
      await tester.tapOn(_key('position-cm'));
      await tester.tapOn(find.byType(StartButton));
      expect(find.byType(StartButton), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tap beside the fields closes the keyboard on the login',
      (tester) async {
    await StartFlow().pump(tester, location: AppRouter.login);
    final l10n = AppLocalizations.of(tester.element(find.byType(LoginPage)))!;
    addTearDown(tester.view.resetViewInsets);

    await tester.tapOn(_key('login-email'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    expect(find.text(l10n.startNewHere), findsNothing);

    // From one field to the next it stays up.
    await tester.tapOn(_key('login-password'));
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.tap(find.text(l10n.startLoginTitle));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tapOn(find.text(l10n.startNewHere));
    expect(find.text(l10n.startNameTitle), findsOneWidget);
  });

  testWidgets('the keyboard covers neither the field nor the button',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await StartFlow().pump(tester, location: AppRouter.register);
    await tester.type('register-name', 'Mads');
    await tester.tapOn(find.text('Fortsæt'));
    await tester.tap(_key('register-password'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final field = tester.getRect(_key('register-password'));
    final button = tester.getRect(find.byType(StartButton));
    expect(button.bottom, lessThanOrEqualTo(367));
    expect(field.bottom, lessThanOrEqualTo(button.top));
    expect(field.top, greaterThan(0));
    debugDefaultTargetPlatformOverride = null;
  });
}
