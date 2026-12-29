import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_events_timeline.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final hold in [Duration.zero, const Duration(milliseconds: 800)]) {
      testWidgets('drag reorders in scrolling page on $platform after $hold',
          (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        List<int>? saved;
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(platform: platform),
          locale: const Locale('da'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: [
                const SizedBox(height: 150),
                MatchEventsTimeline(
                  events: List.generate(
                      3,
                      (i) => MatchEventDetails(
                            id: i + 1,
                            eventId: 1,
                            teamId: 1,
                            type: MatchEventType.goal,
                            minute: (i + 1) * 10,
                            goalscorerUserName: 'Player ${i + 1}',
                          )),
                  canAddEvent: false,
                  canReorderEvents: true,
                  onAddEvent: () {},
                  onDeleteEvent: (_) {},
                  onReorderEvents: (ids) async {
                    saved = ids;
                  },
                ),
                const SizedBox(height: 800),
              ]),
            ),
          ),
        ));
        await tester.tap(find.text('Rediger'));
        await tester.pumpAndSettle();
        final handle = find.byType(ReorderableDragStartListener).first;
        final start = tester.getTopLeft(handle) + const Offset(3, 24);
        final target = tester
            .getBottomRight(
              find.byKey(const ValueKey('match-event-timeline-3')),
            )
            .dy;
        final gesture = await tester.startGesture(start);
        await tester.pump(hold);
        await gesture.moveBy(const Offset(0, 25));
        await tester.pump();
        await gesture.moveTo(Offset(start.dx, target));
        await tester.pump(const Duration(milliseconds: 500));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(saved, [2, 1, 3]);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('an opponent goal names the opponent, not a player',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MatchEventsTimeline(
          events: MatchEventDetails.listFromJson(const [
            {'id': 1, 'event_id': 1, 'team_id': 1, 'type': 'OPPONENT_GOAL'},
            // From a newer server: left out instead of breaking the page.
            {'id': 2, 'event_id': 1, 'team_id': 1, 'type': 'SOMETHING_NEW'},
          ]),
          canAddEvent: false,
          canReorderEvents: false,
          onAddEvent: () {},
          onDeleteEvent: null,
          onReorderEvents: null,
          opponentName: 'B.93',
        ),
      ),
    ));
    expect(find.text('B.93'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Mål, B.93')), findsOneWidget);
    expect(find.text('Ukendt spiller'), findsNothing);
    expect(find.byKey(const ValueKey('match-event-timeline-2')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Widget app(Widget child, {double scale = 1}) => MaterialApp(
        locale: const Locale('da'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  MatchEventDetails event(
    int id,
    MatchEventType type, {
    String name = '',
    int? player,
    int? minute,
    String? second,
    int? secondId,
  }) =>
      MatchEventDetails(
        id: id,
        eventId: 1,
        teamId: 1,
        sortOrder: id,
        type: type,
        minute: minute,
        goalscorerUserId: player,
        goalscorerUserName: name,
        assistMakerUserId: secondId,
        assistMakerUserName: second,
      );

  testWidgets('ours is on the left and theirs on the right', (tester) async {
    await tester.pumpWidget(app(MatchEventsTimeline(
      events: [
        event(1, MatchEventType.goal,
            name: 'Ahmed Angriber',
            player: 4,
            minute: 12,
            second: 'Peter Playmaker',
            secondId: 6),
        event(2, MatchEventType.opponentGoal, minute: 31),
        event(3, MatchEventType.yellowCard, name: 'Sofie H', player: 2),
      ],
      canAddEvent: true,
      canReorderEvents: true,
      onAddEvent: () {},
      onDeleteEvent: (_) {},
      onReorderEvents: (_) async {},
      opponentName: 'B.93',
    )));
    double x(String text) => tester.getCenter(find.text(text)).dx;
    expect(x('Ahmed'), lessThan(x("12'")));
    expect(x('Assist: Peter'), lessThan(x("12'")));
    expect(x('B.93'), greaterThan(x("31'")));
    expect(find.text('Gult kort'), findsOneWidget);
    // Nothing to change by accident before "Rediger".
    expect(find.byTooltip('Slet hændelse'), findsNothing);
    expect(find.text('+ Tilføj hændelse'), findsNothing);
  });

  testWidgets('"Rediger" opens for adding and deleting, and closes again',
      (tester) async {
    var adds = 0;
    final deleted = <int>[];
    await tester.pumpWidget(app(MatchEventsTimeline(
      events: [
        event(1, MatchEventType.goal, name: 'Ahmed A', player: 4),
        event(2, MatchEventType.redCard, name: 'Ahmed B', player: 5),
      ],
      canAddEvent: true,
      canReorderEvents: true,
      onAddEvent: () => adds++,
      onDeleteEvent: deleted.add,
      onReorderEvents: (_) async {},
    )));
    // Two with the same first name get an initial.
    expect(find.text('Ahmed A.'), findsOneWidget);
    expect(find.text('Ahmed B.'), findsOneWidget);
    await tester.tap(find.text('Rediger'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-match-event-2')));
    await tester.tap(find.text('+ Tilføj hændelse'));
    expect(deleted, [2]);
    expect(adds, 1);
    await tester.tap(find.text('Færdig'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('delete-match-event-2')), findsNothing);
  });

  testWidgets('large text on a small phone fits', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(
      scale: 2,
      MatchEventsTimeline(
        events: [
          event(1, MatchEventType.substitution,
              name: 'Christoffer Andersen',
              player: 4,
              minute: 90,
              second: 'Alexander Mortensen',
              secondId: 6),
          event(2, MatchEventType.opponentGoal, minute: 91),
        ],
        canAddEvent: true,
        canReorderEvents: true,
        onAddEvent: () {},
        onDeleteEvent: (_) {},
        onReorderEvents: (_) async {},
        opponentName: 'Frederiksberg Boldklub',
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Rediger'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
