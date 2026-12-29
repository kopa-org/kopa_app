import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/component/match/match_events_timeline.dart';
import 'package:kopa/component/match/match_poll_details_card.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/event_attendance_details.dart';
import 'package:kopa/model/external_player_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/match/post_match_details_page.dart';
import 'package:kopa/theme/app_theme.dart';

void main() {
  testWidgets('a played match shows score, player, events and team in order',
      (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime(2026, 1, 1, 19);
    var adds = 0;
    var loans = 0;
    EventAttendanceDetails attendance(int id, String name,
            {bool attending = true, bool? selected = true}) =>
        EventAttendanceDetails(
          id: id,
          userDetails: _user(now, id: id, name: name),
          isAttending: attending,
          isSelected: selected,
          createdAt: now,
          updatedAt: now,
        );
    await tester.pumpWidget(_app(PostMatchDetailsPage(
      match: MatchDetails(
        id: 1,
        homeTeam: 'Kopa IF',
        awayTeam: 'Fremad',
        homeTeamScore: 3,
        awayTeamScore: 1,
        date: now,
        location: 'Kopa Stadion',
        createdAt: now,
        updatedAt: now,
        attendanceDetailsList: [
          attendance(1, 'Anna Ank'),
          attendance(2, 'Bent Bænk', selected: false),
          attendance(3, 'Carl Væk', attending: false),
        ],
        externalPlayerDetailsList: [
          ExternalPlayerDetails(
            id: 7,
            eventId: 1,
            name: 'Lone Lånt',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      ),
      user: _user(now),
      onAddEvent: () => adds++,
      onAddExternalPlayer: () => loans++,
      tasksSection: const Text('Tasks content'),
    )));

    expect(find.text('3–1'), findsWidgets);
    final tops = [
      find.byType(MatchPollDetailsCard),
      find.byType(MatchEventsTimeline),
      find.text('Holdet'),
      find.text('Tasks content'),
    ].map((finder) => tester.getTopLeft(finder).dy).toList();
    expect(tops, [...tops]..sort());

    // Only those who played.
    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('Lone'), findsOneWidget);
    expect(find.text('Bent'), findsNothing);
    expect(find.text('Carl'), findsNothing);

    await tester.tap(find.text('+ Tilføj hændelse'));
    await tester.tap(find.byKey(const ValueKey('match-add-external-player')));
    expect((adds, loans), (1, 1));
    expect(tester.takeException(), isNull);
  });

  for (final isLeader in [true, false]) {
    for (final hasPoll in [true, false]) {
      testWidgets('player of the match: leader=$isLeader, poll=$hasPoll',
          (tester) async {
        final now = DateTime(2026, 1, 1);
        var creates = 0;
        var edits = 0;
        await tester.pumpWidget(_app(PostMatchDetailsPage(
          match: MatchDetails(
            id: 1,
            homeTeam: 'Kopa IF',
            awayTeam: 'Fremad',
            date: now,
            location: 'Kopa Stadion',
            createdAt: now,
            updatedAt: now,
            matchPollDetails: hasPoll
                ? MatchPollDetails(
                    id: 1,
                    eventId: 1,
                    playerOfTheMatchDetails: _user(now),
                    playerOfTheMatchVotes: 3,
                    matchPollUserVotesDetails: const [],
                    createdAt: now,
                    updatedAt: now,
                  )
                : null,
          ),
          user: _user(now, isTeamOwner: isLeader),
          onAddEvent: () {},
          onCreateMatchPoll: () => creates++,
          onEditMatchPoll: () => edits++,
        )));

        expect(find.text('Kampens spiller'), findsOneWidget);
        if (hasPoll) {
          expect(find.text('Owner'), findsOneWidget);
          expect(find.text('3 stemmer'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey('match-poll-card')));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Rediger afstemning'));
        } else {
          await tester.tap(find.text('Opret afstemning'));
        }
        expect((creates, edits), hasPoll ? (0, 1) : (1, 0));
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Widget _app(Widget home) => MaterialApp(
      theme: AppTheme.lightTheme,
      locale: const Locale('da'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

UserDetails _user(
  DateTime now, {
  int id = 1,
  String name = 'Owner',
  bool isTeamOwner = true,
}) =>
    UserDetails(
      id: id,
      name: name,
      email: 'user$id@example.com',
      isTeamOwner: isTeamOwner,
      roleId: 2,
      createdAt: now,
      updatedAt: now,
      teamDetails: null,
    );
