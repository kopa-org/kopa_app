import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_event_type.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/page/match/after_match/after_match_repository.dart';
import 'package:kopa/page/match/after_match/after_match_state.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/utils/crash_reporting.dart';

/// Score, scorers with assists, and the player of the match, one step at a
/// time.
///
/// Each step is saved when the user leaves it forward, so leaving halfway
/// keeps what is done. Before goals and votes are sent, the match is read
/// again: what is already there, from a request whose answer got lost or
/// from a teammate's phone, is taken over instead of being sent twice.
class AfterMatchCubit extends Cubit<AfterMatchState> {
  /// Without a [match] only the score can be entered.
  AfterMatchCubit({
    required this.match,
    required this.user,
    required int? homeScore,
    required int? awayScore,
    required Future<void> Function(int home, int away) saveScore,
    this.repository = const AfterMatchRepository(),
  })  : _saveScore = saveScore,
        super(AfterMatchState(
          home: homeScore ?? 0,
          away: awayScore ?? 0,
          savedScore: match?.hasFinalScore ?? false
              ? (match!.homeTeamScore!, match.awayTeamScore!)
              : null,
          ownIsHome: match?.isOwnTeamHome(user?.teamDetails?.title) ?? true,
        ));

  /// A typo further up than this has never been a real result.
  static const maxGoals = 20;

  final MatchDetails? match;
  final UserDetails? user;
  final AfterMatchRepository repository;
  final Future<void> Function(int home, int away) _saveScore;

  bool _loaded = false;

  /// Our goals on the server, as last seen.
  final _known = <int, MatchEventDetails>{};
  int? _pollId;

  /// Whether a poll was sent whose answer never came.
  bool _pollSent = false;

  /// The result saved in this visit; null when nothing changed.
  (int, int)? get result => _changed ? state.savedScore : null;
  bool _changed = false;

  void _set(AfterMatchState next) {
    if (!isClosed) emit(next);
  }

  void _go(AfterMatchStep step, {required bool forward}) => _set(
        state.copyWith(
          step: step,
          forward: forward,
          busy: false,
          asking: () => null,
          lastGoal: () => null,
          error: () => null,
        ),
      );

  void _fail(AfterMatchError error, Object cause, StackTrace stack) {
    CrashReporting.logWebError(cause, stack);
    _set(state.copyWith(busy: false, error: () => error));
  }

  // Score

  void changeScore({required bool home, required int by}) {
    if (state.busy) return;
    final current = home ? state.home : state.away;
    final next = (current + by).clamp(0, math.max(maxGoals, current));
    if (next == current) return;
    _set(state.copyWith(
      home: home ? next.toInt() : null,
      away: home ? null : next.toInt(),
      error: () => null,
    ));

    // Goals that no longer fit go, last given first. Goals that are saved
    // stay: which of them was wrong is for the user to say.
    final goals = [...state.goals];
    while (goals.length > state.own && goals.last.saved == null) {
      goals.removeLast();
    }
    if (goals.length != state.goals.length) {
      _set(state.copyWith(goals: goals, lastGoal: () => null));
    }
  }

  Future<void> saveScore() async {
    if (state.busy) return;
    final score = (state.home, state.away);
    _set(state.copyWith(busy: true, error: () => null));

    if (score != state.savedScore) {
      try {
        await _saveScore(score.$1, score.$2);
      } catch (error, stack) {
        return _fail(AfterMatchError.score, error, stack);
      }
      _changed = true;
      _set(state.copyWith(savedScore: score));
    }

    final match = this.match;
    if (match == null) return _set(state.copyWith(busy: false, done: true));
    if (!_loaded) {
      try {
        _load(await repository.getMatch(match.id));
      } catch (error, stack) {
        return _fail(AfterMatchError.players, error, stack);
      }
    }
    _go(_after(AfterMatchStep.score), forward: true);
  }

  void _load(MatchDetails match) {
    final participants =
        playersByLine(matchParticipants(match), attackFirst: true);
    final events = _ourGoals(match);
    for (final event in events) {
      _known[event.id] = event;
    }
    _set(state.copyWith(participants: participants));
    _set(state.copyWith(goals: [for (final event in events) _goal(event)]));
    if (match.matchPollDetails case final poll?) _takeOver(poll);
    _loaded = true;
  }

  // Steps

  AfterMatchStep _after(AfterMatchStep step) => switch (step) {
        AfterMatchStep.score when state.showsGoals => AfterMatchStep.goals,
        AfterMatchStep.score ||
        AfterMatchStep.goals when state.showsVote =>
          AfterMatchStep.vote,
        _ => AfterMatchStep.finish,
      };

  /// One step back; while asking for an assist, back to the scorers.
  void back() {
    if (state.busy) return;
    if (state.asking != null) return undoGoal();
    final step = switch (state.step) {
      AfterMatchStep.finish when state.showsVote => AfterMatchStep.vote,
      AfterMatchStep.finish ||
      AfterMatchStep.vote when state.showsGoals =>
        AfterMatchStep.goals,
      _ => AfterMatchStep.score,
    };
    _go(step, forward: false);
  }

  // Goals

  /// Gives [player] the next goal, or the assist when that is being asked.
  void tapScorer(MatchPlayer player) {
    if (state.busy) return;
    final asking = state.asking;
    if (asking != null) {
      if (player.stableId == state.goals[asking].scorer.stableId) return;
      return _answerAssist(player);
    }
    final index = state.goals.length;
    if (index >= state.own) return;
    final ask = !state.assistsOff && state.scorers.length > 1;
    _set(state.copyWith(
      goals: [...state.goals, AfterMatchGoal(scorer: player)],
      asking: () => ask ? index : null,
      askingFresh: true,
      lastGoal: () => index,
      error: () => null,
    ));
  }

  void _answerAssist(MatchPlayer? player) {
    final index = state.asking;
    if (index == null || state.busy) return;
    _set(state.copyWith(
      goals: [...state.goals]..[index] = state.goals[index].withAssist(player),
      asking: () => null,
      lastGoal: () => index,
      error: () => null,
    ));
  }

  void noAssist() => _answerAssist(null);

  void stopAskingForAssists() {
    if (state.busy) return;
    _answerAssist(null);
    _set(state.copyWith(assistsOff: true));
  }

  void askForAssistsAgain() => _set(state.copyWith(assistsOff: false));

  /// Opens a given goal again, to change its assist or take it away.
  void editGoal(int index) {
    if (state.busy || index >= state.goals.length || index == state.asking) {
      return;
    }
    // Another goal is only half given: finish that one first.
    if (state.asking != null && state.askingFresh) noAssist();
    _set(state.copyWith(asking: () => index, askingFresh: false));
  }

  /// Takes the last goal back. While changing an older goal it only closes
  /// the question.
  void undoGoal() {
    if (state.busy) return;
    if (state.asking != null && !state.askingFresh) {
      return _set(state.copyWith(asking: () => null, lastGoal: () => null));
    }
    if (state.goals.isEmpty) return;
    _removeGoal(state.goals.length - 1);
  }

  void removeEditedGoal() {
    final index = state.asking;
    if (index == null || state.busy) return;
    _removeGoal(index);
  }

  void _removeGoal(int index) {
    final goals = [...state.goals]..removeAt(index);
    _set(state.copyWith(
      goals: goals,
      hasRemovedGoals: _removedIds(goals).isNotEmpty,
      asking: () => null,
      lastGoal: () => null,
      error: () => null,
    ));
  }

  Set<int> _removedIds(List<AfterMatchGoal> goals) =>
      _known.keys.toSet().difference({
        for (final goal in goals)
          if (goal.saved != null) goal.saved!.id,
      });

  Future<void> saveGoals() async {
    if (state.busy || state.asking != null || state.hasTooManyGoals) return;
    if (!state.goalsNeedSaving) {
      return _go(_after(AfterMatchStep.goals), forward: true);
    }
    _set(state.copyWith(busy: true, error: () => null));
    try {
      final fresh = await repository.getMatch(match!.id);
      if (!_takeOverGoals(fresh)) {
        return _set(state.copyWith(
          busy: false,
          error: () => AfterMatchError.goalsFromOthers,
        ));
      }

      // New goals first and deletions last: if it stops halfway, nothing
      // that was saved before is lost.
      final replaced = await _createGoals();
      for (final id in _removedIds(state.goals)) {
        await repository.deleteEvent(id);
        _known.remove(id);
        _changed = true;
      }
      _set(state.copyWith(hasRemovedGoals: false));
      if (replaced.isNotEmpty) await _keepOrder(fresh, replaced);
    } catch (error, stack) {
      return _fail(AfterMatchError.goals, error, stack);
    }
    _go(_after(AfterMatchStep.goals), forward: true);
  }

  /// Lines our goals up with the server's. False when there are goals the
  /// user has not seen: they look first and then go on.
  bool _takeOverGoals(MatchDetails fresh) {
    final events = {for (final event in _ourGoals(fresh)) event.id: event};
    _known.removeWhere((id, _) => !events.containsKey(id));
    final goals = [
      for (final goal in state.goals)
        goal.saved == null || events.containsKey(goal.saved!.id)
            ? goal
            : goal.withSaved(null),
    ];
    var allSeen = true;
    for (final event in events.values) {
      if (_known.containsKey(event.id)) continue;
      _known[event.id] = event;
      final index =
          goals.indexWhere((goal) => goal.needsSaving && goal.isSameAs(event));
      if (index >= 0) {
        goals[index] = goals[index].withSaved(event);
      } else {
        goals.add(_goal(event));
        allSeen = false;
      }
    }
    _set(state.copyWith(
      goals: goals,
      hasRemovedGoals: _removedIds(goals).isNotEmpty,
    ));
    return allSeen;
  }

  /// Sends the goals that are new or changed, in one request. Returns the
  /// new id for each goal that took the place of an older one.
  Future<Map<int, int>> _createGoals() async {
    final goals = [...state.goals];
    final indexes = [
      for (final (index, goal) in goals.indexed)
        if (goal.needsSaving) index,
    ];
    if (indexes.isEmpty) return const {};

    final commands = [
      for (final index in indexes)
        CreateMatchEventCommand(
          eventId: match!.id,
          type: MatchEventType.goal,
          minute: goals[index].minute,
          teamId: user!.teamDetails!.id,
          goalscorerUserId: goals[index].scorer.userId,
          goalscorerExternalPlayerId: goals[index].scorer.externalPlayerId,
          assistMakerUserId: goals[index].assist?.userId,
          assistMakerExternalPlayerId: goals[index].assist?.externalPlayerId,
        ),
    ];
    final ids = await repository.createEvents(commands);
    _changed = true;
    if (ids.length != indexes.length) {
      // Trying again reads the match and finds what was saved.
      throw StateError('${indexes.length} goals sent, ${ids.length} saved');
    }

    final replaced = <int, int>{};
    for (final (position, index) in indexes.indexed) {
      final goal = goals[index];
      final event = MatchEventDetails(
        id: ids[position],
        eventId: match!.id,
        type: MatchEventType.goal,
        minute: goal.minute,
        teamId: user!.teamDetails!.id,
        goalscorerUserId: goal.scorer.userId,
        goalscorerExternalPlayerId: goal.scorer.externalPlayerId,
        goalscorerUserName: goal.scorer.name,
        assistMakerUserId: goal.assist?.userId,
        assistMakerExternalPlayerId: goal.assist?.externalPlayerId,
        assistMakerUserName: goal.assist?.name,
      );
      if (goal.saved case final old?) replaced[old.id] = event.id;
      _known[event.id] = event;
      goals[index] = goal.withSaved(event);
      AppAnalytics.logEvent(
        'match_event_added',
        parameters: {'event_type': MatchEventType.goal.name},
      );
    }
    _set(state.copyWith(
      goals: goals,
      hasRemovedGoals: _removedIds(goals).isNotEmpty,
    ));
    return replaced;
  }

  /// A changed goal is saved as a new one, which the server puts last. Moves
  /// it back to where it was. Only the order is at stake, so a failure does
  /// not stop anybody.
  Future<void> _keepOrder(MatchDetails fresh, Map<int, int> replaced) async {
    final before = [...?fresh.matchEventDetailsList]..sort((a, b) {
        final byOrder = (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });
    final ours = {for (final goal in state.goals) goal.saved!.id};
    final order = <int>{
      for (final event in before)
        if (replaced[event.id] case final id?)
          id
        else if (event.type != MatchEventType.goal ||
            !_isOurs(event) ||
            ours.contains(event.id))
          event.id,
      ...ours,
    };
    try {
      await repository.reorderEvents(match!.id, order.toList());
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
    }
  }

  static bool _isOurs(MatchEventDetails event) =>
      event.type == MatchEventType.goal &&
      AfterMatchGoal.scorerIdOf(event) != null;

  /// Goals with a scorer. One whose player is deleted cannot be changed here.
  static List<MatchEventDetails> _ourGoals(MatchDetails match) =>
      [...?match.matchEventDetailsList?.where(_isOurs)]..sort((a, b) {
          final byOrder = (a.sortOrder ?? 0).compareTo(b.sortOrder ?? 0);
          return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
        });

  AfterMatchGoal _goal(MatchEventDetails event) => AfterMatchGoal(
        scorer: _player(
          event.goalscorerUserId,
          event.goalscorerExternalPlayerId,
          event.goalscorerUserName,
        ),
        assist: AfterMatchGoal.assistIdOf(event) == null
            ? null
            : _player(
                event.assistMakerUserId,
                event.assistMakerExternalPlayerId,
                event.assistMakerUserName ?? '?',
              ),
        minute: event.minute,
        saved: event,
      );

  /// The player as they are in the grid. Somebody with a goal who is not
  /// among the participants is added to it.
  MatchPlayer _player(int? userId, int? externalPlayerId, String name) {
    final player = MatchPlayer(
      userId: userId,
      externalPlayerId: userId == null ? externalPlayerId : null,
      name: name,
    );
    for (final other in state.scorers) {
      if (other.stableId == player.stableId) return other;
    }
    _set(state.copyWith(alsoCredited: [...state.alsoCredited, player]));
    return player;
  }

  // Player of the match

  void vote(MatchPlayer player) {
    if (state.busy) return;
    _set(state.copyWith(
      votes: [...state.votes, player],
      voteSkipped: false,
      error: () => null,
    ));
  }

  void undoVote() {
    if (state.busy || state.votes.isEmpty) return;
    _set(state.copyWith(
      votes: state.votes.sublist(0, state.votes.length - 1),
      error: () => null,
    ));
  }

  void skipVote() {
    if (state.busy) return;
    _set(state.copyWith(voteSkipped: true));
    _go(AfterMatchStep.finish, forward: true);
  }

  Future<void> saveVotes() async {
    if (state.busy || state.votes.isEmpty) return;
    final counts = state.voteCounts;
    if (!AfterMatchState.sameCounts(counts, state.savedVotes)) {
      _set(state.copyWith(busy: true, error: () => null));
      final votes = _commands(counts);
      try {
        final poll = (await repository.getMatch(match!.id)).matchPollDetails;
        if (poll == null) {
          _pollSent = true;
          _pollId = await repository.createPoll(match!.id, votes);
          _logPoll('match_poll_created', votes);
        } else if (!AfterMatchState.sameCounts(counts, _countsOf(poll))) {
          if (poll.id != _pollId && !_pollSent) {
            _takeOver(poll);
            return _set(state.copyWith(
              busy: false,
              error: () => AfterMatchError.voteFromOthers,
            ));
          }
          await repository.updatePoll(poll.id, votes);
          _pollId = poll.id;
          _logPoll('match_poll_updated', votes);
        } else {
          _pollId = poll.id;
        }
      } catch (error, stack) {
        return _fail(AfterMatchError.vote, error, stack);
      }
      _changed = true;
      _set(state.copyWith(savedVotes: counts, winners: state.leaders));
    }
    _go(AfterMatchStep.finish, forward: true);
  }

  static void _logPoll(String event, List<UserVote> votes) =>
      AppAnalytics.logEvent(event, parameters: {'vote_count': votes.length});

  /// Most votes first: the server names the first one with the top count.
  List<UserVote> _commands(Map<int, int> counts) {
    final players = {for (final player in state.votes) player.stableId: player};
    final order = counts.keys.toList()
      ..sort((a, b) {
        final byVotes = counts[b]!.compareTo(counts[a]!);
        if (byVotes != 0) return byVotes;
        return state.votes
            .indexOf(players[a]!)
            .compareTo(state.votes.indexOf(players[b]!));
      });
    return [
      for (final id in order)
        UserVote(
          userId: players[id]!.userId,
          externalPlayerId: players[id]!.externalPlayerId,
          votes: counts[id]!,
        ),
    ];
  }

  static Map<int, int> _countsOf(MatchPollDetails poll) => {
        for (final vote in poll.matchPollUserVotesDetails)
          if (vote.numberOfVotes > 0)
            vote.userId ?? -vote.externalPlayerId!: vote.numberOfVotes,
      };

  /// Shows the votes that are already on the server.
  void _takeOver(MatchPollDetails poll) {
    _pollId = poll.id;
    final counts = _countsOf(poll);
    final winner = poll.playerOfTheMatchDetails;
    final external = poll.playerOfTheMatchExternalPlayerDetails;
    final winners = [
      for (final vote in poll.winningVotes)
        _participant(vote.userId, vote.externalPlayerId,
            vote.userName ?? vote.externalPlayerName ?? '?'),
      if (poll.winningVotes.isEmpty)
        if (winner != null)
          MatchPlayer.user(winner)
        else if (external != null)
          MatchPlayer.external(external),
    ];
    _set(state.copyWith(
      savedVotes: counts,
      winners: winners,
      voteSkipped: false,
      // Only participants can get votes when the poll is saved again.
      votes: [
        for (final player in state.participants)
          for (var i = 0; i < (counts[player.stableId] ?? 0); i++) player,
      ],
    ));
  }

  MatchPlayer _participant(int? userId, int? externalPlayerId, String name) =>
      state.participants.firstWhere(
        (player) => player.stableId == (userId ?? -(externalPlayerId ?? 0)),
        orElse: () => MatchPlayer(
          userId: userId,
          externalPlayerId: userId == null ? externalPlayerId : null,
          name: name,
        ),
      );
}
