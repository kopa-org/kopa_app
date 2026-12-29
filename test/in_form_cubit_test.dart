import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/cubits/in_form_cubit.dart';
import 'package:kopa/cubits/in_form_state.dart';
import 'package:kopa/model/in_form.dart';
import 'package:kopa/model/season_details.dart';
import 'package:kopa/state/app_data_changes.dart';

void main() {
  group('InFormCubit', () {
    test('loads the season\'s leaderboard by default', () async {
      final cubit = InFormCubit(
        seasonsLoader: (_) async => const [],
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) async {
          expect(teamId, 12);
          expect(period, InFormPeriod.currentSeason);
          expect(position, isNull);
          return _leaderboard(period, position);
        },
      );

      await cubit.load(12);

      expect(cubit.state.status, InFormStatus.loaded);
      expect(cubit.state.leaderboard?.rows.single.userName, 'Anders');
    });

    test('changing period and position reloads with selected filters',
        () async {
      final requests = <String>[];
      final cubit = InFormCubit(
        seasonsLoader: (_) async => const [],
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) async {
          requests.add('${period.wire}:${position ?? 'all'}');
          return _leaderboard(period, position);
        },
      );

      await cubit.load(12);
      await cubit.selectPeriod(InFormPeriod.rollingThreeMonths);
      await cubit.selectPosition('striker');

      expect(requests, [
        'current_season:all',
        'rolling_3_months:all',
        'rolling_3_months:striker',
      ]);
      expect(cubit.state.position, 'striker');
    });

    test('a past season can be picked under the season period', () async {
      final requests = <String>[];
      final active = SeasonDetails(
        id: 2,
        teamId: 12,
        name: 'Efterår 2026',
        startsOn: DateTime(2026, 8, 1),
        endsOn: null,
        isActive: true,
      );
      final past = SeasonDetails(
        id: 1,
        teamId: 12,
        name: 'Forår 2026',
        startsOn: DateTime(2026, 2, 1),
        endsOn: DateTime(2026, 7, 31),
        isActive: false,
      );
      final cubit = InFormCubit(
        seasonsLoader: (_) async => [active, past],
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) async {
          requests.add('${period.wire}:${seasonId ?? 'active'}');
          return _leaderboard(period, position);
        },
      );

      await cubit.load(12);
      expect(cubit.state.selectedSeason, active);
      expect(cubit.state.isViewingPastSeason, isFalse);

      await cubit.selectSeason(past);
      expect(cubit.state.isViewingPastSeason, isTrue);

      // The rolling period ignores the picked season.
      await cubit.selectPeriod(InFormPeriod.rollingThreeMonths);
      expect(cubit.state.isViewingPastSeason, isFalse);

      await cubit.selectPeriod(InFormPeriod.currentSeason);
      await cubit.showActiveSeason();

      expect(requests, [
        'current_season:active',
        'current_season:1',
        'rolling_3_months:active',
        'current_season:1',
        'current_season:active',
      ]);
    });

    test('emits empty when no players have points', () async {
      final cubit = InFormCubit(
        seasonsLoader: (_) async => const [],
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) async =>
            InFormLeaderboard(
          period: period.wire,
          position: position,
          rows: const [],
        ),
      );

      await cubit.load(12);
      expect(cubit.state.status, InFormStatus.empty);
    });

    test('loads the user\'s own latest match, for the same period', () async {
      final requests = <String>[];
      final cubit = InFormCubit(
        ownUserId: 1,
        seasonsLoader: (_) async => const [],
        loader: _anyLeaderboard,
        playerLoader: ({
          required int teamId,
          required int playerId,
          required InFormPeriod period,
          int? seasonId,
        }) async {
          requests.add('$playerId:${period.wire}');
          return _breakdown;
        },
      );
      addTearDown(cubit.close);

      await cubit.load(12);
      expect(cubit.state.ownLatestMatch?.eventId, 9);
      expect(requests, ['1:current_season']);
    });

    test('leaves the latest match out when it cannot be fetched', () async {
      final cubit = InFormCubit(
        ownUserId: 1,
        seasonsLoader: (_) async => const [],
        loader: _anyLeaderboard,
        playerLoader: ({
          required int teamId,
          required int playerId,
          required InFormPeriod period,
          int? seasonId,
        }) async =>
            throw Exception('offline'),
      );
      addTearDown(cubit.close);

      await cubit.load(12);
      expect(cubit.state.status, InFormStatus.loaded);
      expect(cubit.state.ownLatestMatch, isNull);
    });

    test('a slow answer never replaces a newer one', () async {
      final slow = Completer<InFormLeaderboard>();
      final cubit = InFormCubit(
        seasonsLoader: (_) async => const [],
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) =>
            position == null
                ? slow.future
                : Future.value(_leaderboard(period, position)),
      );
      addTearDown(cubit.close);

      final first = cubit.load(12);
      await cubit.selectPosition('striker');
      slow.complete(_leaderboard(InFormPeriod.currentSeason, null));
      await first;
      expect(cubit.state.leaderboard?.position, 'striker');
    });

    test('new data refreshes the table; a failed refresh keeps it', () async {
      final changes = StreamController<AppDataChange>.broadcast();
      addTearDown(changes.close);
      var calls = 0;
      final cubit = InFormCubit(
        seasonsLoader: (_) async => const [],
        dataChanges: changes.stream,
        loader: ({
          required int teamId,
          required InFormPeriod period,
          String? position,
          int? seasonId,
        }) async {
          if (++calls > 1) throw Exception('offline');
          return _leaderboard(period, position);
        },
      );
      addTearDown(cubit.close);

      await cubit.load(12);
      changes.add(AppDataChange.results);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(calls, 2);
      expect(cubit.state.status, InFormStatus.loaded);
      expect(cubit.state.leaderboard?.rows, hasLength(1));
    });
  });
}

Future<InFormLeaderboard> _anyLeaderboard({
  required int teamId,
  required InFormPeriod period,
  String? position,
  int? seasonId,
}) async =>
    _leaderboard(period, position);

final _breakdown = InFormPlayerBreakdown.fromJson({
  'user_id': 1,
  'period': 'current_season',
  'total': 42,
  'can_edit_position': false,
  'can_edit_match_data': false,
  'matches': [
    for (final id in [9, 8])
      {
        'event_id': id,
        'opponent': 'Modstander $id',
        'is_home_team': true,
        'position': 'striker',
        'stats': {'position': 'striker'},
        'override': <String, dynamic>{},
        'total': id,
        'entries': <dynamic>[],
      },
  ],
  'bonuses': <dynamic>[],
  'entries': <dynamic>[],
});

InFormLeaderboard _leaderboard(
  InFormPeriod period,
  String? position,
) {
  return InFormLeaderboard(
    period: period.wire,
    position: position,
    rows: const [
      InFormLeaderboardRow(
        rank: 1,
        userId: 1,
        userName: 'Anders',
        position: 'striker',
        rankChange: 1,
        latestRound: 12,
        pointsToFirst: 0,
        total: 42,
      ),
    ],
  );
}
