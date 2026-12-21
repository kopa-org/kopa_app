import 'package:kopa/component/adaptive/platform.dart';
import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/cupertino.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/state/user_votes_state.dart';
import 'package:provider/provider.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/page/match_polls/create_match_poll_page.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/match_polls_cubit.dart';
import 'package:kopa/cubits/match_polls_state.dart';
import 'package:kopa/component/match/match_poll_details_card.dart';
import 'package:kopa/theme/app_colors.dart';

class MatchPollsListPage extends StatefulWidget {
  const MatchPollsListPage({super.key});

  @override
  State<MatchPollsListPage> createState() => _MatchPollsListPageState();
}

class _MatchPollsListPageState extends State<MatchPollsListPage> {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MatchPollsCubit()..load(),
      child: const _MatchPollsListView(),
    );
  }
}

class _MatchPollsListView extends StatelessWidget {
  const _MatchPollsListView();

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthCubit>().state.user;

    return SizedBox(
      height: double.infinity,
      child: CupertinoPageScaffold(
        backgroundColor: AppColors.of(context).background,
        navigationBar: CupertinoNavigationBar(
          transitionBetweenRoutes: false,
          middle: Text(AppLocalizations.of(context)!.uiPolls),
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () {
              Navigator.of(context)
                  .popUntil((route) => route.settings.name == '/');
            },
            child: Icon(
              appBackIcon(context),
              semanticLabel: AppLocalizations.of(context)!.uiBack,
            ),
          ),
          trailing: user?.canManageTeam == true
              ? CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => _showCreateMatchPoll(context),
                  child: Icon(
                    CupertinoIcons.add,
                    semanticLabel:
                        AppLocalizations.of(context)!.matchPollCreateAction,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        child: SafeArea(
          child: BlocBuilder<MatchPollsCubit, MatchPollsState>(
            builder: (context, state) {
              if (state.isLoading) {
                return const Center(child: AppSpinner());
              }

              if (state.status == MatchPollsStatus.failure) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 50.0),
                    child: Text(
                      state.errorMessage ??
                          AppLocalizations.of(context)!.uiCouldNotFetchPolls,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (state.rows.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: 50.0),
                    child: Text(
                      AppLocalizations.of(context)!.uiNoPollsFound,
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                child: CupertinoListSection.insetGrouped(
                  dividerMargin: 0,
                  additionalDividerMargin: 0,
                  children: List.generate(state.rows.length, (index) {
                    final row = state.rows[index];
                    final matchPoll = row.matchPoll;

                    return CupertinoListTile(
                      onTap: () => showCupertinoModalPopup<void>(
                        context: context,
                        builder: (_) => Material(
                          type: MaterialType.transparency,
                          child: SafeArea(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * 0.7,
                                  ),
                                  child: SingleChildScrollView(
                                    child:
                                        MatchPollDetailsCard(poll: matchPoll),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      padding: const EdgeInsets.only(
                        top: 20.0,
                        bottom: 20.0,
                        left: 20,
                        right: 20,
                      ),
                      title: Text(row.playerName),
                      subtitle: Text(
                        '${_matchNameFor(state, matchPoll.eventId)} - ${DateHelper.getFormattedDate(matchPoll.createdAt)}',
                      ),
                      additionalInfo: Text(
                        AppLocalizations.of(context)!
                            .uiVotes2(matchPoll.playerOfTheMatchVotes),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateMatchPoll(BuildContext context) async {
    await Navigator.of(context).push(
      createMatchPollPageRoute<Object?>(
        child: BlocProvider.value(
          value: context.read<MatchPollsCubit>(),
          child: ChangeNotifierProvider(
            create: (context) => UserVotesState(),
            child: const CreateMatchPollPage(loadFullMatch: true),
          ),
        ),
      ),
    );
  }

  String _matchNameFor(MatchPollsState state, int matchId) {
    for (final match in state.matches) {
      if (match.id == matchId) {
        return match.matchName;
      }
    }
    return currentL10n.uiUnknownMatch;
  }
}
