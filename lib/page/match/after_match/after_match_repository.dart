import 'package:kopa/model/create_match_event_command.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/repository/match_polls_repository.dart';
import 'package:kopa/repository/match_repository.dart';

/// What the after-match flow reads and saves, in one place so tests can see
/// exactly what is sent.
class AfterMatchRepository {
  const AfterMatchRepository();

  Future<MatchDetails> getMatch(int matchId) =>
      MatchRepository.getMatch(matchId);

  Future<List<int>> createEvents(List<CreateMatchEventCommand> events) =>
      MatchRepository.createMatchEvents(events);

  Future<void> deleteEvent(int eventId) =>
      MatchRepository.deleteMatchEvent(eventId);

  Future<void> reorderEvents(int matchId, List<int> eventIds) =>
      MatchRepository.reorderMatchEvents(matchId, eventIds);

  Future<int> createPoll(int matchId, List<UserVote> votes) =>
      MatchPollsRepository.createMatchPoll(matchId, votes);

  Future<void> updatePoll(int pollId, List<UserVote> votes) =>
      MatchPollsRepository.updateMatchPoll(pollId, votes);
}
