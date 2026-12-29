import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/button/expandable_fab.dart';
import 'package:kopa/component/card/all_games_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/future_handler.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/match/match_answer_sheet.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/scaffold/tab_page_header.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/match_programme_cubit.dart';
import 'package:kopa/cubits/match_programme_state.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/model/event_type.dart';
import 'package:kopa/page/match/create_match_page.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/season/season_selector.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

class MatchProgrammePage extends StatefulWidget {
  const MatchProgrammePage({super.key});

  @override
  State<MatchProgrammePage> createState() => _MatchProgrammePageState();
}

class _MatchProgrammePageState extends State<MatchProgrammePage> {
  late Future<UserDetails> currentUser;
  final _createFabKey = GlobalKey<ExpandableFabState>();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().state.user;
    if (user == null) {
      currentUser = Future.error(
          Exception('Ingen bruger fundet. Log venligst ind igen.'));
    } else {
      currentUser = Future.value(user);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final teamId = context.read<AuthCubit>().state.user?.teamDetails?.id;
    return BlocProvider(
      create: (_) {
        final cubit = MatchProgrammeCubit()..loadMatches();
        if (teamId != null) cubit.loadSeasons(teamId);
        return cubit;
      },
      child: PageScaffold.tab(
        title: AppLocalizations.of(context)!.uiMatchSchedule,
        // Android: Material FAB. iOS puts "+" in the page header instead.
        floatingActionButton: usesNavBarAddButton(context)
            ? null
            : FutureHandler<UserDetails>(
                future: currentUser,
                loadingIndicator: const SizedBox.shrink(),
                onError: (_) => const SizedBox.shrink(),
                // Everybody on the team can add matches and trainings.
                onSuccess: (context, user) {
                  if (!_canCreateEvents(context, user)) {
                    return const SizedBox.shrink();
                  }
                  final l10n = AppLocalizations.of(context)!;

                  // Arc of icon actions, styled like the match details FAB.
                  void create(KopaEventType eventType) {
                    _createFabKey.currentState?.close();
                    showCreateEvent(context, eventType);
                  }

                  return ExpandableFab(
                    key: _createFabKey,
                    distance: 104,
                    openButtonKey: const ValueKey('create-match-fab'),
                    heroTag: 'create-match-fab',
                    tooltip: l10n.eventCreateTitle,
                    backgroundColor: colors.grass,
                    foregroundColor: colors.white,
                    children: [
                      FloatingActionButton(
                        heroTag: 'create-match-fab-match',
                        tooltip: l10n.eventCreateMatch,
                        backgroundColor: colors.surface,
                        foregroundColor: colors.dirt,
                        onPressed: () => create(KopaEventType.match),
                        child: const Icon(Icons.sports_soccer),
                      ),
                      FloatingActionButton(
                        heroTag: 'create-match-fab-training',
                        tooltip: l10n.eventCreateTraining,
                        backgroundColor: colors.surface,
                        foregroundColor: colors.sky,
                        onPressed: () => create(KopaEventType.training),
                        child: const Icon(Icons.fitness_center),
                      ),
                    ],
                  );
                },
              ),
        body: const _MatchList(),
      ),
    );
  }
}

/// Everybody on the team can add matches and trainings, except while
/// looking at a finished season, which is read-only.
bool _canCreateEvents(BuildContext context, UserDetails user) {
  if (user.teamDetails == null) return false;
  return !context.select(
    (MatchProgrammeCubit cubit) => cubit.state.isViewingPastSeason,
  );
}

Future<void> showCreateEvent(
  BuildContext context,
  KopaEventType eventType,
) async {
  final cubit = context.read<MatchProgrammeCubit>();
  if (!context.mounted) return;

  await showCupertinoModalBottomSheet(
    expand: true,
    context: context,
    builder: (modalContext) => BlocProvider.value(
      value: cubit,
      child: CreateMatchPage(
        matches: cubit.state.matches,
        eventType: eventType,
      ),
    ),
  );
}

class _MatchList extends StatefulWidget {
  const _MatchList();

  @override
  State<_MatchList> createState() => _MatchListState();
}

class _MatchListState extends State<_MatchList> {
  final _scrollController = ScrollController();
  final _listViewKey = GlobalKey();
  final Map<int, GlobalKey> _matchKeys = {};
  bool _hasScheduledInitialScroll = false;
  int? _scrolledSeasonId;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MatchProgrammeCubit, MatchProgrammeState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _MatchProgrammeHeader(state: state),
            Expanded(child: _buildContent(context, state)),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, MatchProgrammeState state) {
    if (state.status == MatchProgrammeStatus.failure) {
      return ErrorMessage(
        message:
            AppLocalizations.of(context)!.uiSomethingWentWrongPleaseTryAgain,
        onRetry: () =>
            context.read<MatchProgrammeCubit>().loadMatches(forceRefresh: true),
      );
    }

    if (state.isLoading) {
      return const LoadingIndicator();
    }

    // Each season opens at its start, then (for the active season) scrolls to
    // the latest played match.
    if (_scrolledSeasonId != state.selectedSeasonId) {
      _scrolledSeasonId = state.selectedSeasonId;
      _hasScheduledInitialScroll = false;
    }
    _syncMatchKeys(state.matches);
    if (!state.isViewingPastSeason) _scheduleInitialScroll(state.matches);

    return _buildMatchList(context, state);
  }

  Widget _buildMatchList(BuildContext context, MatchProgrammeState state) {
    final matches = state.matches;
    final pastSeason = state.isViewingPastSeason ? state.selectedSeason : null;
    final l10n = AppLocalizations.of(context)!;
    final ownTeamName =
        context.read<AuthCubit>().state.user?.teamDetails?.title;
    final ownTeamLogoDesign =
        context.read<AuthCubit>().state.user?.teamDetails?.logoDesign;
    final currentUser = context.read<AuthCubit>().state.user;
    final currentUserId = currentUser?.id;

    if (matches.isEmpty && pastSeason == null) {
      return Center(child: Text(l10n.uiNoMatchesFound));
    }

    final list = ListView(
      key: _listViewKey,
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: Spacing.screenPadding.copyWith(
        top: Spacing.sm,
        bottom: Spacing.screenPadding.bottom +
            mainTabBottomContentPadding(context) +
            (usesNavBarAddButton(context) ? 0 : floatingButtonClearance),
      ),
      children: [
        if (pastSeason != null) ...[
          PastSeasonBanner(
            season: pastSeason,
            onBackToCurrent: () =>
                context.read<MatchProgrammeCubit>().showActiveSeason(),
          ),
          const SizedBox(height: Spacing.sm),
          SeasonResultSummary(matches: matches, ownTeamName: ownTeamName),
          const SizedBox(height: Spacing.itemGap),
        ],
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Spacing.xl),
            child: Text(
              l10n.matchSeasonNoMatches,
              textAlign: TextAlign.center,
            ),
          )
        else
          AllGamesCard(
            matches: matches,
            ownTeamName: ownTeamName,
            ownTeamLogoDesign: ownTeamLogoDesign,
            currentUserId: currentUserId,
            currentUserPlaysMatches: currentUser?.playsMatches ?? true,
            // Today is not in a season that is over.
            showToday: pastSeason == null,
            matchItemKeys: _matchKeys,
            onMatchTap: (match) => _openMatch(context, match),
            onAnswer: pastSeason != null || currentUserId == null
                ? null
                : (match) => _answer(context, match, currentUserId),
            onEnterResult: (match) => _enterResult(context, match),
          ),
      ],
    );

    // Teammates' changes don't reach an open list by themselves.
    return RefreshIndicator.adaptive(
      onRefresh: () => context
          .read<MatchProgrammeCubit>()
          .loadMatches(showLoading: false, forceRefresh: true),
      child: list,
    );
  }

  void _syncMatchKeys(List<MatchDetails> matches) {
    final matchIds = matches.map((match) => match.id).toSet();
    _matchKeys.removeWhere((matchId, _) => !matchIds.contains(matchId));

    for (final match in matches) {
      _matchKeys.putIfAbsent(match.id, GlobalKey.new);
    }
  }

  void _scheduleInitialScroll(List<MatchDetails> matches) {
    if (_hasScheduledInitialScroll || matches.isEmpty) return;

    _hasScheduledInitialScroll = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToLatestPlayedMatchIfNeeded(matches);
    });
  }

  void _scrollToLatestPlayedMatchIfNeeded(List<MatchDetails> matches) {
    if (!_scrollController.hasClients) return;

    final sortedMatches = matches.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final unplayedMatches = sortedMatches
        .where((match) => !match.hasMatchBeenPlayed)
        .toList(growable: false);

    if (unplayedMatches.isNotEmpty &&
        _areAllMatchesFullyVisible(unplayedMatches)) {
      return;
    }

    final targetMatch = _latestPlayedMatch(sortedMatches);
    if (targetMatch == null) return;

    final targetContext = _matchKeys[targetMatch.id]?.currentContext;
    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      alignment: 0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  bool _areAllMatchesFullyVisible(List<MatchDetails> matches) {
    final listRenderObject = _listViewKey.currentContext?.findRenderObject();
    if (listRenderObject is! RenderBox) return false;

    final viewportTop = listRenderObject.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + listRenderObject.size.height;

    for (final match in matches) {
      final renderObject =
          _matchKeys[match.id]?.currentContext?.findRenderObject();
      if (renderObject is! RenderBox) return false;

      final itemTop = renderObject.localToGlobal(Offset.zero).dy;
      final itemBottom = itemTop + renderObject.size.height;
      if (itemTop < viewportTop || itemBottom > viewportBottom) return false;
    }

    return true;
  }

  MatchDetails? _latestPlayedMatch(List<MatchDetails> sortedMatches) {
    for (final match in sortedMatches.reversed) {
      if (match.hasMatchBeenPlayed) return match;
    }

    return null;
  }

  Future<void> _answer(BuildContext context, MatchDetails match, int userId) {
    final cubit = context.read<MatchProgrammeCubit>();
    return showMatchAnswerSheet(
      context,
      match: match,
      coachPicks: MatchAnswer.of(match, userId).coachPicks,
      onAnswer: (going) {
        AppAnalytics.logEvent(
          going ? 'match_registered' : 'match_declined',
          parameters: {'source': 'match_programme'},
        );
        return cubit.answerEvent(match, going: going, userId: userId);
      },
    );
  }

  /// Opens the score sheet straight from the list, so the result can be
  /// entered without opening the match first.
  Future<void> _enterResult(BuildContext context, MatchDetails match) async {
    AppAnalytics.logEvent(
      'match_result_entry_opened',
      parameters: {'source': 'match_programme_reminder'},
    );
    final score = await showMatchScoreSheet(
      context: context,
      match: match,
      homeTeam: match.homeTeam,
      awayTeam: match.awayTeam,
      homeScore: match.homeTeamScore,
      awayScore: match.awayTeamScore,
      onSave: (home, away) =>
          MatchRepository.updateMatchScore(match.id, home, away),
    );
    if (score == null) return;

    // Saving publishes the result; every listening cubit refreshes.
    AppAnalytics.logEvent('match_score_updated');
  }

  Future<void> _openMatch(
    BuildContext context,
    MatchDetails matchDetails,
  ) async {
    AppAnalytics.logEvent(
      'match_opened',
      parameters: {'source': 'match_programme'},
    );
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => MatchDetailsPage(
          matchId: matchDetails.id,
          initialMatch: matchDetails,
          showBottomNavigationBar: false,
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (context.mounted) {
      context.read<MatchProgrammeCubit>().loadMatches(
            showLoading: false,
            forceRefresh: true,
          );
    }
  }
}

/// Page title with the season at the end of the row.
class _MatchProgrammeHeader extends StatelessWidget {
  final MatchProgrammeState state;

  const _MatchProgrammeHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final season = state.selectedSeason;
    final canChangeSeason = state.seasons.length > 1;
    final l10n = AppLocalizations.of(context)!;
    final addActions = _iosAddActions(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.sm,
        Spacing.md,
        Spacing.sm,
      ),
      // iOS's "+" for new matches and trainings sits in the tab bar, or in
      // this header when the page is shown without one. Android uses the FAB.
      child: TabBarAddActions(
        buttonKey: const ValueKey('create-match-fab'),
        label: l10n.eventCreateTitle,
        actions: addActions,
        child: TabPageHeader(
          title: l10n.uiMatchSchedule,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.sm,
            children: [
              if (season != null)
                SeasonSelectorButton(
                  season: season,
                  onTap: canChangeSeason ? () => _pickSeason(context) : null,
                ),
              if (addActions.isNotEmpty && !usesTabBarAddButton(context))
                NavBarAddButton(
                  key: const ValueKey('create-match-fab'),
                  label: l10n.eventCreateTitle,
                  actions: addActions,
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<AddAction> _iosAddActions(BuildContext context) {
    final user = context.read<AuthCubit>().state.user;
    if (!usesNavBarAddButton(context) ||
        user == null ||
        !_canCreateEvents(context, user)) {
      return const [];
    }
    final l10n = AppLocalizations.of(context)!;
    return [
      AddAction(
        label: l10n.eventCreateMatch,
        icon: Icons.sports_soccer,
        onPressed: () => showCreateEvent(context, KopaEventType.match),
      ),
      AddAction(
        label: l10n.eventCreateTraining,
        icon: Icons.fitness_center,
        onPressed: () => showCreateEvent(context, KopaEventType.training),
      ),
    ];
  }

  Future<void> _pickSeason(BuildContext context) async {
    final cubit = context.read<MatchProgrammeCubit>();
    final picked = await showSeasonPicker(
      context,
      seasons: cubit.state.seasons,
      selected: cubit.state.selectedSeason,
    );
    if (picked != null) await cubit.selectSeason(picked);
  }
}
