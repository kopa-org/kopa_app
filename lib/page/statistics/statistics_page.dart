import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/card/kopa_card.dart';
import 'package:kopa/component/error_message.dart';
import 'package:kopa/component/loading_indicator.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/scaffold/tab_page_header.dart';
import 'package:kopa/component/season/season_selector.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/in_form_cubit.dart';
import 'package:kopa/cubits/statistics_cubit.dart';
import 'package:kopa/cubits/statistics_state.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/season_stats.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/in_form/in_form_page.dart';
import 'package:kopa/page/statistics/personal_tab.dart';
import 'package:kopa/page/statistics/players_tab.dart';
import 'package:kopa/page/statistics/stat_widgets.dart';
import 'package:kopa/page/statistics/team_tab.dart';
import 'package:kopa/theme/spacing.dart';

enum StatisticsTab { personal, team, players, inForm }

class StatisticsPage extends StatelessWidget {
  const StatisticsPage({super.key});

  /// The open tab. It is remembered for as long as the app is open.
  static final tab = ValueNotifier(StatisticsTab.personal);

  /// Goes to the statistics with [tab] open, for links from other pages.
  static void open(BuildContext context, StatisticsTab tab) {
    StatisticsPage.tab.value = tab;
    context.go(AppRouter.statistics);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (teamId, userId) = context.select(
      (AuthCubit cubit) =>
          (cubit.state.user?.teamDetails?.id, cubit.state.user?.id),
    );

    return PageScaffold.tab(
      title: l10n.navStatistics,
      body: teamId == null
          ? Center(child: Text(l10n.uiNoTeamSelected))
          : MultiBlocProvider(
              key: ValueKey('statistics-$teamId-$userId'),
              providers: [
                BlocProvider(
                  create: (_) => StatisticsCubit(teamId: teamId)..load(),
                ),
                // Created, and loaded, the first time "I form" is opened.
                BlocProvider(
                  create: (context) => InFormCubit(ownUserId: userId)
                    ..showSeason(
                      context.read<StatisticsCubit>().state.selectedSeasonId,
                    )
                    ..load(teamId),
                ),
              ],
              child: const _StatisticsView(),
            ),
    );
  }
}

class _StatisticsView extends StatefulWidget {
  const _StatisticsView();

  @override
  State<_StatisticsView> createState() => _StatisticsViewState();
}

class _StatisticsViewState extends State<_StatisticsView> {
  final _scroll = ScrollController();
  PlayerMetric _metric = PlayerMetric.goals;

  /// "I form" has been open, so its cubit is there to be kept up to date.
  bool _inFormOpened = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _openTab(StatisticsTab tab) {
    StatisticsPage.tab.value = tab;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: StatisticsPage.tab,
      builder: (context, tab, _) {
        if (tab == StatisticsTab.inForm) _inFormOpened = true;
        return BlocConsumer<StatisticsCubit, StatisticsState>(
          listenWhen: (before, after) =>
              before.selectedSeasonId != after.selectedSeasonId,
          listener: (context, state) {
            if (!_inFormOpened) return;
            context.read<InFormCubit>().showSeason(state.selectedSeasonId);
          },
          builder: (context, state) => RefreshIndicator.adaptive(
            color: context.colors.grass,
            onRefresh: tab == StatisticsTab.inForm
                ? () => context.read<InFormCubit>().refresh()
                : () => context.read<StatisticsCubit>().refresh(),
            child: ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                top: Spacing.sm,
                bottom: Spacing.lg + mainTabBottomContentPadding(context),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
                  child: _header(context, state, tab),
                ),
                const SizedBox(height: Spacing.lg),
                _content(context, state, tab),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    StatisticsState state,
    StatisticsTab tab,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final season = state.selectedSeason;
    // "I form" has its own periods, and its season among the filters.
    final showsSeason = tab != StatisticsTab.inForm;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          // The title stays in place on "I form", which has no season here.
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: TabPageHeader(
              title: l10n.navStatistics,
              trailing: season == null || !showsSeason
                  ? null
                  : SeasonSelectorButton(
                      season: season,
                      onTap: state.seasons.length > 1
                          ? () => _pickSeason(context)
                          : null,
                    ),
            ),
          ),
        ),
        const SizedBox(height: Spacing.md),
        StatTabs(
          labels: [
            l10n.statisticsTabPersonal,
            l10n.statisticsTabTeam,
            l10n.statisticsTabPlayers,
            l10n.statisticsTabInForm,
          ],
          selected: tab.index,
          onSelected: (i) => _openTab(StatisticsTab.values[i]),
        ),
        if (showsSeason && state.isViewingPastSeason && season != null) ...[
          const SizedBox(height: Spacing.itemGap),
          PastSeasonBanner(
            season: season,
            onBackToCurrent: () =>
                context.read<StatisticsCubit>().showActiveSeason(),
          ),
        ],
      ],
    );
  }

  Widget _content(
    BuildContext context,
    StatisticsState state,
    StatisticsTab tab,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<StatisticsCubit>();

    if (tab == StatisticsTab.inForm) {
      return InFormSection(
        onSeasonSelected: (season) => season == null
            ? cubit.showActiveSeason()
            : cubit.selectSeason(season),
      );
    }

    if (state.status == StatisticsStatus.failure) {
      return ErrorMessage(
        message: l10n.uiSomethingWentWrongPleaseTryAgain,
        onRetry: cubit.load,
      );
    }
    final user = context.read<AuthCubit>().state.user;
    final stats = state.seasonStats(user?.id);
    if (stats == null) return const LoadingIndicator();

    if (stats.isEmpty) return const _EmptySeason();

    return switch (tab) {
      StatisticsTab.personal => PersonalTab(
          stats: stats,
          onOpenMetric: (metric) {
            setState(() => _metric = metric);
            _openTab(StatisticsTab.players);
          },
        ),
      StatisticsTab.team => TeamTab(
          stats: stats,
          // DBU's table is the one being played now.
          standings: state.isViewingPastSeason ? null : state.standings,
          user: user,
        ),
      StatisticsTab.players || StatisticsTab.inForm => PlayersTab(
          stats: stats,
          metric: _metric,
          onMetricChanged: (metric) => setState(() => _metric = metric),
        ),
    };
  }

  Future<void> _pickSeason(BuildContext context) async {
    final cubit = context.read<StatisticsCubit>();
    final picked = await showSeasonPicker(
      context,
      seasons: cubit.state.seasons,
      selected: cubit.state.selectedSeason,
    );
    if (picked != null) await cubit.selectSeason(picked);
  }
}

class _EmptySeason extends StatelessWidget {
  const _EmptySeason();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: KopaCard(
        borderRadius: 20,
        padding: const EdgeInsets.all(Spacing.lg),
        child: Column(
          spacing: Spacing.sm,
          children: [
            Text(
              l10n.statisticsNoFormYet,
              textAlign: TextAlign.center,
              style: context.text(20, weight: FontWeight.w700, spacing: -.6),
            ),
            Text(
              l10n.statisticsEmptyHint,
              textAlign: TextAlign.center,
              style: context.text(16, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
