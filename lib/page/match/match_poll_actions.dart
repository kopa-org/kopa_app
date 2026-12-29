import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/cubits/match_polls_cubit.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/page/match_polls/create_match_poll_page.dart';
import 'package:kopa/state/user_votes_state.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:provider/provider.dart';

/// Opens the player of the match vote: the one [match] has, or a new one.
/// True when it was saved.
Future<bool> openMatchPollEditor(
  BuildContext context,
  MatchDetails match,
  List<UserDetails> squad,
) async {
  final poll = match.matchPollDetails;
  final initialVotes = [
    if (poll != null)
      for (final vote in poll.matchPollUserVotesDetails)
        if (vote.numberOfVotes > 0)
          UserVote(
            userId: vote.userId,
            externalPlayerId: vote.externalPlayerId,
            votes: vote.numberOfVotes,
          ),
  ];

  final result = await Navigator.of(context).push<MatchPollDetails>(
    createMatchPollPageRoute<MatchPollDetails>(
      child: BlocProvider(
        create: (_) => MatchPollsCubit()
          ..setData(
            squad: squad,
            matches: [match],
            matchPolls: [if (poll != null) poll],
          ),
        child: ChangeNotifierProvider(
          create: (_) => UserVotesState(initialVotes: initialVotes),
          child: CreateMatchPollPage(initialPoll: poll),
        ),
      ),
    ),
  );
  if (result == null) return false;
  AppAnalytics.logEvent(
    poll == null ? 'match_details_motm_created' : 'match_details_motm_updated',
  );
  return true;
}
