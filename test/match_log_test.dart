import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/model/match_log.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/navigation/notification_destination.dart';

void main() {
  test('a match knows its result and who played', () {
    final match = MatchLogEntry.fromJson(const {
      'event_id': 7,
      'date': '2026-10-03T17:00:00Z',
      'opponent': 'Vanløse IF',
      'own_score': 2,
      'opponent_score': 2,
      'players': [
        {'user_id': 1, 'goals': 2, 'player_of_the_match': true},
      ],
    });

    expect(match.isDraw, isTrue);
    expect(match.points, 1);
    expect(match.player(1)!.goals, 2);
    expect(match.player(1)!.playerOfTheMatch, isTrue);
    expect(match.player(1)!.assists, 0);
    expect(match.player(2), isNull);
  });

  test('every stored position gets the colour of its line', () {
    const lines = {
      'goalkeeper': PlayerLine.goalkeeper,
      'centre_back': PlayerLine.defence,
      'back_wingback': PlayerLine.defence,
      'defensive_midfield': PlayerLine.midfield,
      'midfield': PlayerLine.midfield,
      'attacking_midfield': PlayerLine.midfield,
      'winger': PlayerLine.attack,
      'striker': PlayerLine.attack,
      'Målmand': PlayerLine.goalkeeper,
      'Stopper': PlayerLine.defence,
      'Midtbane': PlayerLine.midfield,
      'Angriber': PlayerLine.attack,
      '': PlayerLine.unknown,
      null: PlayerLine.unknown,
    };
    for (final MapEntry(key: position, value: line) in lines.entries) {
      expect(PlayerLine.of(position), line, reason: '$position');
    }
  });

  test('a nudge opens the match and a fine reminder the fine box', () {
    expect(
      notificationDestination(
        {'type': 'signup_nudge', 'match_id': '12'},
        currentTeamId: 1,
      ),
      AppRouter.matchDetailsPath(12),
    );
    expect(
      notificationDestination({'type': 'fine_reminder'}, currentTeamId: 1),
      AppRouter.fineBox,
    );
  });
}
