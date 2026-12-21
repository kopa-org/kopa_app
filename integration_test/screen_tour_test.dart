// Screen tour: logs in with a test account, visits the main screens and
// takes a screenshot of each one, for checking layouts on different devices.
// It only navigates and scrolls; it doesn't change any data.
//
// Run (iOS simulator):
//   flutter drive -d <simulator-id> \
//     --driver=test_driver/integration_test.dart \
//     --target=integration_test/screen_tour_test.dart \
//     --dart-define=DISABLE_PUSH_PROMPT=true \
//     --dart-define=KOPA_TEST_EMAIL=... --dart-define=KOPA_TEST_PASSWORD=...
//
// Screenshots are written to build/screenshots/<device>/ (override with the
// SCREENSHOT_DIR environment variable).

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kopa/main.dart' as app;

const _email = String.fromEnvironment('KOPA_TEST_EMAIL');
const _password = String.fromEnvironment('KOPA_TEST_PASSWORD');

const _routes = <String, String>{
  'home': '/',
  'matches': '/match',
  'statistics': '/statistics',
  'squad': '/profile',
  'fine_box': '/fine-box',
  'player_plus': '/player-plus',
  'profile_settings': '/profile/settings',
};

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpFor(WidgetTester tester, Duration duration) async {
    final end = DateTime.now().add(duration);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<bool> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final end = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 100));
      if (finder.evaluate().isNotEmpty) return true;
    }
    return false;
  }

  Future<void> shot(String name) async {
    await binding.takeScreenshot(name);
  }

  testWidgets('screen tour', (tester) async {
    final originalOnError = FlutterError.onError;
    final originalPlatformOnError = PlatformDispatcher.instance.onError;

    app.main();

    final loginText = find.byWidgetPredicate(
      (w) => w is Text && (w.data == 'Log in' || w.data == 'Log ind'),
    );
    final navigationBar = find.byWidgetPredicate(
      (w) => w is NavigationBar || w is BottomNavigationBar,
    );
    final loggedOut = await pumpUntil(tester, loginText);
    final loggedIn = !loggedOut && navigationBar.evaluate().isNotEmpty;

    if (!loggedIn) {
      if (!loggedOut) {
        await shot('debug_start');
        final texts = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data)
            .whereType<String>()
            .take(30)
            .join(' | ');
        debugPrint('SCREEN_TEXTS: $texts');
      }
      expect(loggedOut, isTrue, reason: 'Neither landing page nor home found');
      await pumpFor(tester, const Duration(seconds: 1));
      await shot('00_landing');

      await tester.tap(loginText.first);
      expect(
        await pumpUntil(tester, find.byType(TextFormField)),
        isTrue,
        reason: 'Login form did not appear',
      );
      await pumpFor(tester, const Duration(seconds: 1));
      await shot('01_login');

      expect(_email.isNotEmpty && _password.isNotEmpty, isTrue,
          reason: 'Pass KOPA_TEST_EMAIL and KOPA_TEST_PASSWORD');
      await tester.enterText(find.byType(TextFormField).at(0), _email);
      await tester.enterText(find.byType(TextFormField).at(1), _password);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.tap(find.byType(ElevatedButton).first);
    }

    // Wait for the main shell (or onboarding) after login.
    await pumpUntil(tester, navigationBar);
    await pumpFor(tester, const Duration(seconds: 2));
    await shot('02_after_login');
    expect(
      find.byType(TextFormField).evaluate().isEmpty,
      isTrue,
      reason: 'Still on the login form: login failed (check the test account)',
    );

    final router = GoRouter.of(tester.element(find.byType(Scaffold).last));

    var index = 3;
    for (final entry in _routes.entries) {
      final prefix = index.toString().padLeft(2, '0');
      index++;
      router.go(entry.value);
      await pumpFor(tester, const Duration(seconds: 4));
      await shot('${prefix}_${entry.key}');

      // Scroll the main list, if the page has one, to see the rest.
      final scrollables = find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      );
      if (scrollables.evaluate().isNotEmpty) {
        await tester.drag(scrollables.last, const Offset(0, -700),
            warnIfMissed: false);
        await pumpFor(tester, const Duration(seconds: 1));
        await shot('${prefix}_${entry.key}_scrolled');
      }
    }

    router.go('/');
    await pumpFor(tester, const Duration(seconds: 1));

    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
  });
}
