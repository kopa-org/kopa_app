import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kopa/component/adaptive/app_message.dart';
import 'package:kopa/component/card/all_games_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/fines/fine_box_summary.dart';
import 'package:kopa/component/home/home_actions.dart';
import 'package:kopa/component/home/home_calendar_overlay.dart';
import 'package:kopa/component/home/home_event_pager.dart';
import 'package:kopa/component/home/home_header.dart';
import 'package:kopa/component/home/home_schedule.dart';
import 'package:kopa/component/home/home_season_end.dart';
import 'package:kopa/component/home/home_statistics.dart';
import 'package:kopa/component/home/home_statistics_deck.dart';
import 'package:kopa/component/home/home_tasks_card.dart';
import 'package:kopa/component/home/home_week_strip.dart';
import 'package:kopa/component/home/latest_match_card.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/match/match_answer_line.dart';
import 'package:kopa/component/match/match_answer_sheet.dart';
import 'package:kopa/component/match/match_team.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/section_header/section_header.dart';
import 'package:kopa/component/standings/standings_preview_card.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/home_cubit.dart';
import 'package:kopa/cubits/home_state.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/page/debug/dbu_import_simulation.dart';
import 'package:kopa/services/push_notifications_service.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final auth = context.read<AuthCubit>();
        return HomeCubit(
          canApproveJoinRequests: () => auth.state.user?.canManageTeam == true,
          currentUserId: () => auth.state.user?.id,
          pushMessages: PushNotificationsService.instance.messageData,
          watchAppLifecycle: true,
        )..fetchDashboardData(auth.state.user?.teamDetails?.id ?? 0);
      },
      child: const _HomeView(),
    );
  }
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Overnight in the background, "today" has moved on.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) setState(() {});
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final user = context.watch<AuthCubit>().state.user;
    if (user == null) return Center(child: Text(l10n.uiUserNotLoggedIn));

    return PageScaffold.tab(
      title: 'Kopa',
      backgroundColor: colors.background,
      showTopBar: false,
      // The page pads for the status bar itself.
      useTopSafeArea: false,
      body: _StatusBarBackdrop(
        child: BlocConsumer<HomeCubit, HomeState>(
          listenWhen: (before, after) =>
              after.answerFailures > before.answerFailures,
          listener: (context, _) => AppMessenger.of(context).show(
            l10n.matchAnswerSaveFailed,
            tone: AppMessageTone.error,
          ),
          builder: (context, state) => switch (state.status) {
            HomeStatus.initial || HomeStatus.loading => const Center(
                child: LoadingIndicator(),
              ),
            HomeStatus.failure => SafeArea(
                child: ErrorMessage(
                  message: l10n.uiCouldNotFetchDashboardData,
                  onRetry: () => context
                      .read<HomeCubit>()
                      .fetchDashboardData(user.teamDetails?.id ?? 0),
                ),
              ),
            HomeStatus.loaded => RefreshIndicator.adaptive(
                color: colors.primary,
                edgeOffset: MediaQuery.paddingOf(context).top,
                onRefresh: () => refreshHome(context),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + Spacing.xs,
                    bottom: mainTabBottomContentPadding(context) + Spacing.lg,
                  ),
                  children: _sections(context, state, user),
                ),
              ),
          },
        ),
      ),
    );
  }

  List<Widget> _sections(
    BuildContext context,
    HomeState state,
    UserDetails user,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final flags = context.watch<AppFeatureFlags>();
    final cubit = context.read<HomeCubit>();
    final now = DateTime.now();
    final upcoming = state.upcomingAt(now);
    final event = state.selectedEventAt(now);
    // Weekly trainings often keep going after the last match; they do not
    // hide that the season is over.
    final seasonOver = !upcoming.any((event) => event.isMatch);
    final missing = matchesMissingResult(state.matches, now);

    final tasks = homeTasksFor(
      l10n,
      user: user,
      // The season's end already asks for the result.
      missingResults: seasonOver ? const [] : missing,
      fineBox: flags.showFineBox ? state.fineBox : null,
      pendingJoinRequests: state.pendingJoinRequests,
      onEnterResult: (match) {
        AppAnalytics.logEvent('home_missing_result_entry_opened');
        enterHomeMatchResult(context, match);
      },
      onPay: () => openHomeFineBox(context),
      onJoinRequests: () => openHomeJoinRequests(context),
    );

    final statistics = switch (state.statistics) {
      final loaded? when flags.showStatistics => HomeStatistics.of(
          userId: user.id,
          statistics: loaded,
          matchLog: state.matchLog,
          inForm: state.inForm,
        ),
      _ => null,
    };
    final fineBox = flags.showFineBox ? state.fineBox : null;
    final standings = state.dbuStandings;

    return [
      HomeHeader(
        user: user,
        pendingJoinRequests: state.pendingJoinRequests,
        onOpenProfile: () => openHomeProfile(context),
        onOpenCalendar: () => showHomeCalendarOverlay(
          context: context,
          events: state.matches,
          onEventTap: (match) => openHomeMatch(context, match, 'home_calendar'),
        ),
      ),
      if (seasonOver) ...[
        HomeSeasonEnd(state: state, currentUser: user),
        if (event != null)
          _Section(
            title: l10n.homeNextTraining,
            child: GameCard(
              key: const ValueKey('home_next_training'),
              match: event,
              currentUserId: user.id,
              onTap: () => openHomeMatch(context, event, 'home_training'),
              onAnswer: () => _askAboutTraining(context, event, user),
            ),
          ),
      ] else if (event != null) ...[
        HomeWeekStrip(
          events: upcoming,
          selected: event,
          now: now,
          onSelected: (event) => cubit.selectEvent(event.id),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: HomeEventPager(
            events: upcoming,
            selected: event,
            ownTeam: user.teamDetails,
            onSelected: (event) => cubit.selectEvent(event.id),
            onOpen: (event) => openHomeMatch(context, event, 'home_hero'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: _AnswerLine(event: event, user: user, state: state),
        ),
      ],
      if (tasks.isNotEmpty)
        _Section(
          title: l10n.homeTasksTitle,
          child: HomeTasksCard(tasks: tasks),
        ),
      if (state.lastMatch case final match?)
        _Section(
          title: l10n.uiLatestMatch,
          onMore: () => openHomeMatch(context, match, 'home_latest'),
          child: _latestMatch(context, match, user, state, statistics),
        ),
      if (statistics != null)
        _Section(
          title: l10n.homeYourStatistics,
          onMore: () => openHomeStatistics(context),
          fullWidth: true,
          child: HomeStatisticsDeck(
            statistics: statistics,
            onOpenStatistics: () => openHomeStatistics(context),
            onOpenInForm: () => openHomeInForm(context),
          ),
        ),
      if (fineBox != null)
        _Section(
          title: l10n.homeFineBox,
          onMore: () => openHomeFineBox(context),
          child: FineBoxSummary(
            fineBox: fineBox,
            onTap: () => openHomeFineBox(context),
          ),
        ),
      // The only way to the league table, for teams that are in one.
      if (standings != null && standings.rows.isNotEmpty)
        _Section(
          title: l10n.uiStandings,
          child: StandingsPreviewCard(
            standings: standings,
            currentUser: user,
          ),
        ),
      if (kDebugMode)
        const Padding(
          padding: EdgeInsets.all(Spacing.md),
          child: DbuImportSimulationButton(),
        ),
    ];
  }

  Widget _latestMatch(
    BuildContext context,
    MatchDetails match,
    UserDetails user,
    HomeState state,
    HomeStatistics? statistics,
  ) {
    final log = state.matchLog.where((entry) => entry.eventId == match.id);
    final form = state.inForm?.matches
        .where((entry) => entry.eventId == match.id && entry.played);
    return LatestMatchCard(
      match: match,
      ownTeam: user.teamDetails,
      ownNumbers:
          statistics == null || log.isEmpty ? null : log.first.player(user.id),
      formPoints: statistics == null || form == null || form.isEmpty
          ? null
          : form.first.total,
      formRank: statistics?.formRank,
      onOpenMatch: () => openHomeMatch(context, match, 'home_latest'),
      onOpenStatistics: () => openHomeStatistics(context),
      onOpenInForm: () => openHomeInForm(context),
    );
  }

  Future<void> _askAboutTraining(
    BuildContext context,
    MatchDetails training,
    UserDetails user,
  ) {
    final cubit = context.read<HomeCubit>();
    return showMatchAnswerSheet(
      context,
      match: training,
      coachPicks: false,
      onAnswer: (going) async {
        _logAnswer(going);
        if (!await cubit.answerEvent(training.id, going: going)) return null;
        final saved = cubit.state.eventDetails[training.id];
        return saved == null
            ? MatchAnswer.saved(training, going: going)
            : MatchAnswer.of(saved, user.id);
      },
    );
  }
}

void _logAnswer(bool going) => AppAnalytics.logEvent(
      going ? 'match_registered' : 'match_declined',
      parameters: {'source': 'home_next_match'},
    );

class _AnswerLine extends StatelessWidget {
  final MatchDetails event;
  final UserDetails user;
  final HomeState state;

  const _AnswerLine({
    required this.event,
    required this.user,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    // The same rules as on match details, so the two always agree.
    final team = MatchTeam(match: event, me: user, squad: state.squad);
    void save(bool going) {
      _logAnswer(going);
      context.read<HomeCubit>().answerEvent(event.id, going: going);
    }

    return MatchAnswerLine(
      // Another event is another question: no sliding from one to the other.
      key: ValueKey('home-answer-${event.id}'),
      status: team.status,
      coachPicks: event.coachPicksTeam,
      queuePosition: team.queuePosition,
      isFull: team.isFull,
      isSaving: state.savingEventId == event.id,
      canAnswer: team.canAnswer,
      going: [
        for (final player in team.players)
          (name: player.name, position: player.position),
      ],
      onOpenTeam: () => openHomeMatch(context, event, 'home_signups'),
      onAccept: () => save(true),
      onDecline: () => save(false),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;

  /// The content runs to the screen's edges and pads itself.
  final bool fullWidth;
  final Widget child;

  const _Section({
    required this.title,
    required this.child,
    this.onMore,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) => Padding(
        // The header is a full 48 high to tap, which is part of the air.
        padding: const EdgeInsets.only(top: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
              child: SectionHeader(
                title: title,
                actionText: AppLocalizations.of(context)!.seeMore,
                onActionPressed: onMore,
                showChevron: true,
              ),
            ),
            fullWidth
                ? child
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
                    child: child,
                  ),
          ],
        ),
      );
}

/// The page runs behind the status bar, where scrolled content would mix with
/// the clock and icons. This fades it out there.
class _StatusBarBackdrop extends StatelessWidget {
  final Widget child;

  const _StatusBarBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    final background = AppColors.of(context).background;

    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: MediaQuery.paddingOf(context).top + Spacing.sm,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    background,
                    background,
                    background.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.75, 1],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
