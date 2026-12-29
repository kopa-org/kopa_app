import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/cubits/match_polls_cubit.dart';
import 'package:kopa/cubits/match_polls_state.dart';
import 'package:kopa/helpers/match_players.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_poll_details.dart';
import 'package:kopa/model/match_player.dart';
import 'package:kopa/model/user_vote.dart';
import 'package:kopa/page/match/after_match/after_match_parts.dart';
import 'package:kopa/page/match/after_match/vote_board.dart';
import 'package:kopa/state/user_votes_state.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:provider/provider.dart';

PageRoute<T> createMatchPollPageRoute<T>({required Widget child}) {
  // A custom transition has no swipe-back, so iOS uses its own page route.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return CupertinoPageRoute<T>(builder: (_) => child);
  }

  return PageRouteBuilder<T>(
    pageBuilder: (context, animation, secondaryAnimation) => child,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curvedAnimation = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curvedAnimation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: child,
        ),
      );
    },
  );
}

class CreateMatchPollPage extends StatefulWidget {
  final MatchPollDetails? initialPoll;
  final bool loadFullMatch;

  const CreateMatchPollPage({
    super.key,
    this.initialPoll,
    this.loadFullMatch = false,
  });

  bool get isEditing => initialPoll != null;

  @override
  State<CreateMatchPollPage> createState() => _CreateMatchPollPageState();
}

class _CreateMatchPollPageState extends State<CreateMatchPollPage> {
  int selectedMatchIndex = 0;
  bool _loadingFullMatch = false;

  @override
  void initState() {
    super.initState();
    if (widget.loadFullMatch) {
      _loadingFullMatch = true;
      _loadFullMatch();
    }
  }

  Future<void> _loadFullMatch() async {
    try {
      await context.read<MatchPollsCubit>().loadFullMatchForPoll();
    } catch (_) {
      if (mounted) {
        await _showError(
            AppLocalizations.of(context)!.matchPollLoadPlayersFailed);
        if (mounted) Navigator.of(context).pop();
      }
    } finally {
      if (mounted) setState(() => _loadingFullMatch = false);
    }
  }

  /// Votes given on this page, so "Fortryd" takes back the last one.
  final _given = <MatchPlayer>[];

  void _vote(MatchPlayer player) {
    final votes = context.read<UserVotesState>();
    votes.updateUserVote(
      player.stableId,
      votes.votesForUser(player.stableId) + 1,
    );
    setState(() => _given.add(player));
  }

  /// Takes back the last vote. Votes from before the page was opened have no
  /// order, so then it is one from whoever has the most.
  void _undo(List<MatchPlayer> candidates) {
    final votes = context.read<UserVotesState>();
    int count(MatchPlayer player) => votes.votesForUser(player.stableId);
    final player = _given.isNotEmpty
        ? _given.last
        : candidates.reduce((a, b) => count(b) > count(a) ? b : a);
    if (count(player) == 0) return;
    votes.updateUserVote(player.stableId, count(player) - 1);
    setState(() {
      if (_given.isNotEmpty) _given.removeLast();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userVotes = context.watch<UserVotesState>();
    final state = context.watch<MatchPollsCubit>().state;
    final l10n = AppLocalizations.of(context)!;
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    final candidates = _candidates(state);
    final votes = {
      for (final player in candidates)
        if (userVotes.votesForUser(player.stableId) > 0)
          player.stableId: userVotes.votesForUser(player.stableId),
    };

    return PageScaffold(
      title: widget.isEditing
          ? l10n.matchPollEditTitle
          : l10n.matchPollCreateTitle,
      showBackButton: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 24,
                children: [
                  StepHeading(
                    title: l10n.afterMatchVoteTitle,
                    subtitle: l10n.afterMatchVoteHint,
                  ),
                  if (_loadingFullMatch)
                    const LoadingIndicator()
                  else if (candidates.isEmpty)
                    Text(l10n.matchPollNoParticipants, style: styles.body)
                  else
                    VoteBoard(
                      players: candidates,
                      votes: votes,
                      onVote: _vote,
                      onUndo:
                          state.isSubmitting ? null : () => _undo(candidates),
                    ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: TallAction(
              child: Button(
                buttonText: state.isSubmitting
                    ? (widget.isEditing
                        ? l10n.matchPollSaving
                        : l10n.matchPollCreating)
                    : (widget.isEditing
                        ? l10n.matchPollSaveAction
                        : l10n.matchPollCreateAction),
                width: double.infinity,
                enabled: !state.isSubmitting && votes.isNotEmpty,
                onPressed: () => _submitPoll(
                  _safeIndex(state.matches.length),
                  userVotes.userVotes,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitPoll(int safeIdx, List<UserVote> userVotes) async {
    final matchPollsCubit = context.read<MatchPollsCubit>();
    final eligibleIds = _candidates(matchPollsCubit.state)
        .map((player) => player.stableId)
        .toSet();
    userVotes =
        userVotes.where((vote) => eligibleIds.contains(vote.stableId)).toList();
    final userVotesState = context.read<UserVotesState>();
    final navigator = Navigator.of(context);
    final updatedOrCreatedPoll = widget.initialPoll == null
        ? await matchPollsCubit.createMatchPoll(
            selectedMatchIndex: safeIdx,
            userVotes: userVotes,
          )
        : await matchPollsCubit.updateMatchPoll(
            matchPollId: widget.initialPoll!.id,
            userVotes: userVotes,
          );

    if (!mounted) return;

    final errorMessage = matchPollsCubit.state.formErrorMessage;
    if (updatedOrCreatedPoll != null) {
      userVotesState.removeAllUserVotes();
      navigator.pop(updatedOrCreatedPoll);
    } else if (errorMessage != null) {
      await _showError(errorMessage);
      if (mounted) {
        matchPollsCubit.clearFormError();
      }
    }
  }

  Future<void> _showError(String message) {
    final l10n = AppLocalizations.of(context)!;

    return showAdaptiveDialog(
      context: context,
      builder: (BuildContext modalContext) => AlertDialog.adaptive(
        title: Text(l10n.matchPollErrorTitle),
        content: Text(message),
        actions: [
          AppDialogAction(
            child: Text(l10n.commonOk),
            onPressed: () => Navigator.of(modalContext).pop(),
          ),
        ],
      ),
    );
  }

  List<MatchPlayer> _candidates(MatchPollsState state) {
    if (state.matches.isEmpty || _loadingFullMatch) return const [];
    final match = state.matches[_safeIndex(state.matches.length)];
    return playersByLine(matchParticipants(match), attackFirst: true);
  }

  int _safeIndex(int length) {
    if (length <= 0) return 0;
    return selectedMatchIndex.clamp(0, length - 1);
  }
}
