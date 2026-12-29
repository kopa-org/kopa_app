// Home and the match list in the real app shell, against the fake backend.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/component/chip/filter_chips.dart';
import 'package:kopa/component/home/home_countdown.dart';
import 'package:kopa/component/match/match_face_off.dart';
import 'package:kopa/l10n/app_localizations_da.dart';
import 'package:kopa/navigation/app_router.dart';

import 'ui_contract/support/app_harness.dart';
import 'ui_contract/support/device_profiles.dart';
import 'ui_contract/support/fixtures.dart';
import 'ui_contract/support/test_roles.dart';

final da = AppLocalizationsDa();

DateTime _day(int days, [int hour = 19]) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days, hour);
}

Map<String, dynamic> _event(
  int id,
  DateTime date, {
  String type = 'MATCH',
  String mode = 'first_come_first_served',
  bool? me,
  int? home,
  int? away,
}) =>
    {
      'id': id,
      'type': type,
      'home_team': type == 'MATCH' ? 'Kopa FC' : null,
      'away_team': type == 'MATCH' ? 'Modstander $id' : null,
      'date': date.toUtc().toIso8601String(),
      'location': 'Fælledparken, bane 3',
      'created_at': '2025-01-01T12:00:00Z',
      'updated_at': '2025-01-01T12:00:00Z',
      'home_team_score': home,
      'away_team_score': away,
      'is_home_team': true,
      'is_current_user_registered': me == true,
      'is_current_user_attending': me,
      'rsvp_selection_mode': mode,
      'attendance_details_list': <Object>[],
    };

/// Serves [events] and lets the app answer them.
void _serve(List<Map<String, dynamic>> events) {
  Map<String, dynamic> find(http.Request request) => events.firstWhere(
      (event) => request.url.pathSegments.contains('${event['id']}'));
  backend
    ..get('/match', (_) => {'matches': events})
    ..get('/match/summaries', (_) => {'matches': events})
    ..get('/match/:id', (request) => {'match': find(request)});
}

Future<void> _open(
  WidgetTester tester, {
  required List<Map<String, dynamic>> events,
  String location = AppRouter.home,
  TestRole role = TestRole.player,
}) async {
  seedDefaultFixtures(backend, role);
  _serve(events);
  await pumpKopaApp(tester,
      user: role.user, device: DeviceProfile.iPhone15, location: location);
}

Finder _dayFinder(DateTime date) =>
    find.byKey(ValueKey('home-day-${date.year}-${date.month}-${date.day}'));

/// Unmounts the app, which stops the countdown.
Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
}

void main() {
  setUpScreenContracts();
  final variant = DeviceVariant([DeviceProfile.iPhone15]);

  testWidgets('tapping a day shows its event', (tester) async {
    await _open(tester, events: [
      _event(1, _day(1)),
      _event(2, _day(3, 18), type: 'TRAINING'),
    ]);
    final card = find.byKey(const ValueKey('home-event-card'));
    expect(find.descendant(of: card, matching: find.text('Modstander 1')),
        findsOneWidget);
    expect(find.byType(HomeCountdown), findsOneWidget);

    await tester.tap(_dayFinder(_day(3)));
    await settle(tester);
    expect(find.descendant(of: card, matching: find.text('Træning')),
        findsOneWidget);
    expect(find.text('Modstander 1'), findsNothing);
    await _close(tester);
  }, variant: variant);

  for (final role in TestRole.values) {
    final leader = role.user.canManageTeam;
    testWidgets('what is waiting shows for ${role.name}: $leader',
        (tester) async {
      await _open(tester, role: role, events: [
        _event(1, _day(-2)),
        _event(2, _day(1), me: true),
      ]);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await settle(tester, duration: const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('home-tasks')),
          leader ? findsOneWidget : findsNothing);
      expect(find.text(da.homeTaskResult('Modstander 1')),
          leader ? findsOneWidget : findsNothing);
      await _close(tester);
    }, variant: variant);
  }

  testWidgets('the card opens the event', (tester) async {
    await _open(tester, events: [_event(1, _day(1))]);
    await tester.tap(find.byKey(const ValueKey('home-open-event')));
    await settle(tester);
    expect(find.byKey(const ValueKey('home-event-card')), findsNothing);
    await _close(tester);
  }, variant: variant);

  testWidgets('the badges fly between the card and the match', (tester) async {
    await _open(tester, events: [_event(1, _day(1)), _event(2, _day(3))]);
    final badges = find.byType(MatchTeamBadge);
    List<Rect> rects() =>
        [for (var i = 0; i < 2; i++) tester.getRect(badges.at(i))];
    Future<List<Rect>> halfway() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      // One of each: a badge in the air is not also at either end.
      expect(badges, findsNWidgets(2));
      return rects();
    }

    final onCard = rects();
    await tester.tap(find.byKey(const ValueKey('home-open-event')));
    final flyingIn = await halfway();
    await settle(tester);
    final inHeader = rects();
    await tester.tap(find.bySemanticsLabel(da.uiBack));
    final flyingOut = await halfway();
    await settle(tester);

    for (var i = 0; i < 2; i++) {
      final between =
          inExclusiveRange(inHeader[i].center.dy, onCard[i].center.dy);
      expect(flyingIn[i].center.dy, between);
      expect(flyingOut[i].center.dy, between);
    }
    expect(rects(), onCard);
    await _close(tester);
  }, variant: variant);

  testWidgets('the same match open in the match tab flies nowhere',
      (tester) async {
    await _open(tester, events: [_event(1, _day(1))]);
    GoRouter.of(tester.element(find.byType(HomeCountdown))).go(AppRouter.match);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('match-entry-1')));
    await settle(tester);
    expect(find.byKey(const ValueKey('match-page-header')), findsOneWidget);

    // A page over all tabs looks for heroes in every one of them.
    final page =
        tester.element(find.byKey(const ValueKey('match-page-header')));
    Navigator.of(page, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await settle(tester, duration: const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await _close(tester);
  }, variant: variant);

  testWidgets('an answer is saved and shown', (tester) async {
    final events = [_event(1, _day(1))];
    await _open(tester, events: events);
    backend.requests.clear();
    backend.post('/match/register', (_) {
      events[0] = _event(1, _day(1), me: true);
      return {'message': 'ok'};
    });

    await tester.tap(find.byKey(const ValueKey('match-rsvp-accept')));
    await settle(tester);
    expect(backend.requests.where((r) => r.startsWith('POST')), hasLength(1),
        reason: '${backend.requests}');
    expect(backend.unhandled, isEmpty);
    expect(find.byKey(const ValueKey('match-answer-status')), findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('an answer that fails says so and can be given again',
      (tester) async {
    await _open(tester, events: [_event(1, _day(1))]);
    backend.post(
        '/match/register', (_) => http.Response('{"error":"nej"}', 500));

    await tester.tap(find.byKey(const ValueKey('match-rsvp-accept')));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(find.text(da.matchAnswerSaveFailed), findsOneWidget);
    expect(find.byKey(const ValueKey('match-rsvp-accept')), findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('chips and cards of the statistics follow each other',
      (tester) async {
    await _open(tester, events: [_event(1, _day(1))]);
    final deck = find.byKey(const ValueKey('home-statistics-deck'));
    final page = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(deck, 200, scrollable: page);
    await tester.drag(page, const Offset(0, -250));
    await settle(tester, duration: const Duration(seconds: 1));
    int selected() =>
        tester.widget<FilterChips>(find.byType(FilterChips)).selectedIndex;

    expect(selected(), 0);
    await tester.fling(deck, const Offset(-250, 0), 1000);
    await settle(tester, duration: const Duration(seconds: 1));
    expect(selected(), 1);

    await tester.tap(find.descendant(
        of: find.byType(FilterChips), matching: find.text('Mål')));
    await settle(tester, duration: const Duration(seconds: 1));
    expect(selected(), 0);
    expect(tester.getTopLeft(deck).dx, 16);
    await _close(tester);
  }, variant: variant);

  testWidgets('swiping the week shows the first event from then on',
      (tester) async {
    await _open(tester, events: [_event(1, _day(1)), _event(2, _day(16))]);
    await tester.fling(find.byKey(const ValueKey('home-week-strip')),
        const Offset(-250, 0), 1000);
    await settle(tester);
    expect(find.text('Modstander 2'), findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('swiping the card goes through the events, and the week follows',
      (tester) async {
    // An event in between on the way to 3 must not be chosen by the strip.
    await _open(tester, events: [
      _event(1, _day(1)),
      _event(2, _day(3), type: 'TRAINING'),
      _event(3, _day(23)),
    ]);
    final pager = find.byKey(const ValueKey('home-event-pager'));
    final card = find.byKey(const ValueKey('home-event-card'));
    Finder on(String text) =>
        find.descendant(of: card, matching: find.text(text));
    Future<void> swipe(double dx) async {
      await tester.fling(pager, Offset(dx, 0), 1000);
      await settle(tester, duration: const Duration(seconds: 1));
      expect(card, findsOneWidget);
      expect(tester.getTopLeft(card).dx, 16);
    }

    await swipe(250); // Nothing before the first.
    expect(on('Modstander 1'), findsOneWidget);
    await swipe(-250);
    expect(on('Træning'), findsOneWidget);
    await swipe(-250);
    expect(on('Modstander 3'), findsOneWidget);
    expect(_dayFinder(_day(23)).hitTestable(), findsOneWidget);
    await swipe(-250); // Nothing after the last.
    expect(on('Modstander 3'), findsOneWidget);
    await swipe(250);
    expect(on('Træning'), findsOneWidget);
    expect(_dayFinder(_day(3)).hitTestable(), findsOneWidget);

    // The next card comes along with the finger; a short pull goes back.
    final gesture = await tester.startGesture(tester.getCenter(pager));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(40, 0));
    await tester.pump();
    expect(card, findsNWidgets(2));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await settle(tester, duration: const Duration(seconds: 1));
    expect(on('Træning'), findsOneWidget);
    expect(card, findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('when only trainings are left, the season is over',
      (tester) async {
    await _open(tester, events: [
      _event(1, _day(-5), home: 2, away: 0),
      _event(2, _day(1), type: 'TRAINING', me: true),
    ]);
    expect(find.byKey(const ValueKey('home-event-card')), findsNothing);
    expect(find.byKey(const ValueKey('home-week-strip')), findsNothing);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('training-entry-2')), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(da.homeNextTraining), findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('the list asks in a sheet and closes it once saved',
      (tester) async {
    final events = [_event(1, _day(1))];
    await _open(tester, events: events, location: AppRouter.match);
    backend.post('/match/register', (_) {
      events[0] = _event(1, _day(1), me: true);
      return {'message': 'ok'};
    });

    await tester.tap(find.byKey(const ValueKey('match-answer-1')));
    await settle(tester, duration: const Duration(seconds: 1));
    final yes = find.byKey(const ValueKey('match-answer-sheet-yes'));
    expect(yes, findsOneWidget);
    await tester.tap(yes);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(da.homeAttendanceGoing), findsOneWidget);
    await settle(tester);
    expect(find.text(da.homeAttendanceGoing), findsNothing);
    expect(find.text('Tilmeldt'), findsOneWidget);
    await _close(tester);
  }, variant: variant);

  testWidgets('the sheet stays open when the answer is not saved',
      (tester) async {
    await _open(tester,
        events: [_event(1, _day(1), mode: 'team_leader_selection')],
        location: AppRouter.match);
    backend.post(
        '/match/register', (_) => http.Response('{"error":"nej"}', 500));
    await tester.tap(find.text('Kan du spille?'));
    await settle(tester, duration: const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('match-answer-sheet-yes')));
    await settle(tester);
    expect(find.text(da.matchAnswerSaveFailed), findsOneWidget);
    expect(
        find.byKey(const ValueKey('match-answer-sheet-yes')), findsOneWidget);
    await _close(tester);
  }, variant: variant);
}
