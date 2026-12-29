import 'package:kopa/model/match_event_details.dart';
import 'package:kopa/model/match_player.dart';

enum AfterMatchStep { score, goals, vote, finish }

/// What went wrong, and so which text to show. Everything can be tried again
/// with the same button.
enum AfterMatchError {
  score,

  /// The score is saved, but the players could not be fetched.
  players,
  goals,

  /// Somebody else added goals meanwhile, and they are now in the list.
  goalsFromOthers,
  vote,

  /// Somebody else chose the player of the match meanwhile.
  voteFromOthers,
}

/// One of the team's goals.
class AfterMatchGoal {
  final MatchPlayer scorer;
  final MatchPlayer? assist;
  final int? minute;

  /// The goal as it is on the server, if it is there.
  final MatchEventDetails? saved;

  const AfterMatchGoal({
    required this.scorer,
    this.assist,
    this.minute,
    this.saved,
  });

  bool get needsSaving =>
      saved == null || assistIdOf(saved!) != assist?.stableId;

  AfterMatchGoal withAssist(MatchPlayer? assist) => AfterMatchGoal(
      scorer: scorer, assist: assist, minute: minute, saved: saved);

  AfterMatchGoal withSaved(MatchEventDetails? saved) => AfterMatchGoal(
      scorer: scorer, assist: assist, minute: minute, saved: saved);

  bool isSameAs(MatchEventDetails event) =>
      scorerIdOf(event) == scorer.stableId &&
      assistIdOf(event) == assist?.stableId;

  static int? scorerIdOf(MatchEventDetails event) =>
      _stableId(event.goalscorerUserId, event.goalscorerExternalPlayerId);

  static int? assistIdOf(MatchEventDetails event) =>
      _stableId(event.assistMakerUserId, event.assistMakerExternalPlayerId);

  static int? _stableId(int? userId, int? externalPlayerId) =>
      userId ?? (externalPlayerId == null ? null : -externalPlayerId);
}

class AfterMatchState {
  final AfterMatchStep step;

  /// Whether the last step change went forward; decides which way it slides.
  final bool forward;

  final int home;
  final int away;
  final (int, int)? savedScore;
  final bool ownIsHome;

  /// Who can score and be voted for. Empty until the match is loaded.
  final List<MatchPlayer> participants;

  /// Players outside [participants] who already have a goal or an assist.
  final List<MatchPlayer> alsoCredited;

  final List<AfterMatchGoal> goals;

  /// Saved goals the user took away, still to be deleted.
  final bool hasRemovedGoals;

  /// The goal whose assist is being asked for.
  final int? asking;

  /// Whether [asking] is about a goal that was just given.
  final bool askingFresh;

  /// "Spring over for resten af målene".
  final bool assistsOff;

  /// The goal the status line is about.
  final int? lastGoal;

  /// One entry per vote, in the order they were given.
  final List<MatchPlayer> votes;

  /// The votes on the server, by [MatchPlayer.stableId].
  final Map<int, int> savedVotes;
  final List<MatchPlayer> winners;
  final bool voteSkipped;

  final bool busy;
  final AfterMatchError? error;

  /// The flow has nothing more to show.
  final bool done;

  const AfterMatchState({
    this.step = AfterMatchStep.score,
    this.forward = true,
    required this.home,
    required this.away,
    this.savedScore,
    this.ownIsHome = true,
    this.participants = const [],
    this.alsoCredited = const [],
    this.goals = const [],
    this.hasRemovedGoals = false,
    this.asking,
    this.askingFresh = false,
    this.assistsOff = false,
    this.lastGoal,
    this.votes = const [],
    this.savedVotes = const {},
    this.winners = const [],
    this.voteSkipped = false,
    this.busy = false,
    this.error,
    this.done = false,
  });

  int get own => ownIsHome ? home : away;
  int get opponent => ownIsHome ? away : home;

  List<MatchPlayer> get scorers => [...participants, ...alsoCredited];

  bool get hasTooManyGoals => goals.length > own;
  int get goalsWithoutName => (own - goals.length).clamp(0, own);
  bool get goalsNeedSaving =>
      hasRemovedGoals || goals.any((goal) => goal.needsSaving);

  bool get showsGoals =>
      goals.isNotEmpty || hasRemovedGoals || (own > 0 && scorers.isNotEmpty);
  bool get showsVote => participants.isNotEmpty;

  Map<int, int> get voteCounts {
    final counts = <int, int>{};
    for (final player in votes) {
      counts.update(player.stableId, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Everybody with the most votes: several when it is a tie.
  List<MatchPlayer> get leaders {
    final counts = voteCounts;
    if (counts.isEmpty) return const [];
    final top = counts.values.reduce((a, b) => a > b ? a : b);
    final seen = <int>{};
    return [
      for (final player in votes)
        if (counts[player.stableId] == top && seen.add(player.stableId)) player,
    ];
  }

  /// Whether closing now would throw away something the user entered.
  bool get hasUnsavedWork =>
      goalsNeedSaving ||
      (votes.isNotEmpty && !voteSkipped && !sameCounts(voteCounts, savedVotes));

  static bool sameCounts(Map<int, int> a, Map<int, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);

  AfterMatchState copyWith({
    AfterMatchStep? step,
    bool? forward,
    int? home,
    int? away,
    (int, int)? savedScore,
    List<MatchPlayer>? participants,
    List<MatchPlayer>? alsoCredited,
    List<AfterMatchGoal>? goals,
    bool? hasRemovedGoals,
    int? Function()? asking,
    bool? askingFresh,
    bool? assistsOff,
    int? Function()? lastGoal,
    List<MatchPlayer>? votes,
    Map<int, int>? savedVotes,
    List<MatchPlayer>? winners,
    bool? voteSkipped,
    bool? busy,
    AfterMatchError? Function()? error,
    bool? done,
  }) =>
      AfterMatchState(
        step: step ?? this.step,
        forward: forward ?? this.forward,
        home: home ?? this.home,
        away: away ?? this.away,
        savedScore: savedScore ?? this.savedScore,
        ownIsHome: ownIsHome,
        participants: participants ?? this.participants,
        alsoCredited: alsoCredited ?? this.alsoCredited,
        goals: goals ?? this.goals,
        hasRemovedGoals: hasRemovedGoals ?? this.hasRemovedGoals,
        asking: asking == null ? this.asking : asking(),
        askingFresh: askingFresh ?? this.askingFresh,
        assistsOff: assistsOff ?? this.assistsOff,
        lastGoal: lastGoal == null ? this.lastGoal : lastGoal(),
        votes: votes ?? this.votes,
        savedVotes: savedVotes ?? this.savedVotes,
        winners: winners ?? this.winners,
        voteSkipped: voteSkipped ?? this.voteSkipped,
        busy: busy ?? this.busy,
        error: error == null ? this.error : error(),
        done: done ?? this.done,
      );
}
