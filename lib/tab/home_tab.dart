import 'package:kopa/component/adaptive/app_spinner.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flip_counter_plus/flip_counter_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/page/debug/dbu_import_simulation.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/component/card/match_hero_card.dart';
import 'package:kopa/component/home/home_bento_card.dart';
import 'package:kopa/component/home/home_calendar_overlay.dart';
import 'package:kopa/component/home/home_carousel_indicator.dart';
import 'package:kopa/component/home/home_fine_box_card.dart';
import 'package:kopa/component/home/home_statistics_strip.dart';
import 'package:kopa/component/home/latest_result_card.dart';
import 'package:kopa/component/home/missing_result_card.dart';
import 'package:kopa/component/home/missing_result_hero.dart';
import 'package:kopa/component/home/season_over_hero.dart';
import 'package:kopa/component/home/season_wrapped_teaser.dart';
import 'package:kopa/component/match/match_result_reminder.dart';
import 'package:kopa/component/match/attendance_response_dropdown.dart';
import 'package:kopa/component/match/match_rsvp_card.dart';
import 'package:kopa/component/scaffold/page_scaffold.dart';
import 'package:kopa/component/standings/standings_preview_card.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/home_cubit.dart';
import 'package:kopa/cubits/home_state.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/dbu_standings.dart';
import 'package:kopa/model/fine_box_details.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/statistics.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/page/match/match_score_sheet.dart';
import 'package:kopa/page/profile/profile_settings_page.dart';
import 'package:kopa/page/wrapped/season_wrapped_page.dart';
import 'package:kopa/repository/match_repository.dart';
import 'package:kopa/services/push_notifications_service.dart';
import 'package:kopa/template/match_detail_template.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

const double _homeHeaderActionSize = 40;

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final teamId =
            context.read<AuthCubit>().state.user?.teamDetails?.id ?? 0;
        return HomeCubit(
          canApproveJoinRequests: () =>
              context.read<AuthCubit>().state.user?.canManageTeam == true,
          pushMessages: PushNotificationsService.instance.messageData,
          watchAppLifecycle: true,
        )..fetchDashboardData(teamId);
      },
      child: const _HomeTabView(),
    );
  }
}

class _HomeTabView extends StatefulWidget {
  const _HomeTabView();

  @override
  State<_HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends State<_HomeTabView> {
  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final currentUser = context.watch<AuthCubit>().state.user;

    if (currentUser == null) {
      return Center(
          child: Text(AppLocalizations.of(context)!.uiUserNotLoggedIn));
    }

    return PageScaffold.tab(
      title: 'Kopa',
      backgroundColor: appColors.background,
      showTopBar: false,
      // The SliverAppBar pads for the status bar itself.
      useTopSafeArea: false,
      body: _StatusBarBackdrop(
        child: RefreshIndicator.adaptive(
          color: appColors.primary,
          edgeOffset: MediaQuery.paddingOf(context).top,
          onRefresh: () async {
            await context
                .read<HomeCubit>()
                .fetchDashboardData(currentUser.teamDetails!.id);
          },
          child: BlocBuilder<HomeCubit, HomeState>(
            builder: (context, state) {
              if (state.status == HomeStatus.initial ||
                  state.status == HomeStatus.loading) {
                return const Center(child: AppSpinner.large());
              }

              if (state.status == HomeStatus.failure) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.lg),
                    child: Text(
                      state.errorMessage ??
                          AppLocalizations.of(context)!
                              .uiCouldNotFetchDashboardData,
                      style:
                          appTextStyles.body.copyWith(color: appColors.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              final upcomingMatches = _upcomingMatches(state);
              final playedMatches = _playedMatches(state);
              final nextMatch = upcomingMatches.isEmpty
                  ? state.nextMatch
                  : upcomingMatches.first;
              final latestMatch = state.lastMatch ??
                  (playedMatches.isEmpty ? null : playedMatches.last);
              void openCalendar() {
                showHomeCalendarOverlay(
                  context: context,
                  events: state.matches,
                  onEventTap: (match) =>
                      _openMatch(context, match, 'home_calendar'),
                );
              }

              // Upcoming matches get the countdown and hero carousel; once no
              // match is left the season-end heroes take the top spot.
              final showMatchBand =
                  upcomingMatches.any((match) => match.isMatch);
              // Matches the hero no longer shows that still lack a result.
              final heroMatchIds = {for (final m in upcomingMatches) m.id};
              final overdueResults = [
                for (final m
                    in matchesMissingResult(state.matches, DateTime.now()))
                  if (!heroMatchIds.contains(m.id)) m,
              ];

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    backgroundColor: appColors.background,
                    surfaceTintColor: AppColors.transparent,
                    foregroundColor: appColors.grass,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    pinned: false,
                    floating: false,
                    snap: false,
                    centerTitle: true,
                    title: Row(
                      //mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          'assets/logos/logomark_outline_foreground.svg',
                          height: 32,
                          colorFilter: ColorFilter.mode(
                            appColors.grass,
                            BlendMode.srcIn,
                          ),
                        ),
                        const SizedBox(width: Spacing.sm),
                        Text(
                          'Kopa',
                          style: appTextStyles.h5.copyWith(
                            color: appColors.grass,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      _HomeHeaderActionButton(
                        tooltip: AppLocalizations.of(context)!.uiCalendar,
                        icon: Icons.calendar_today_outlined,
                        onPressed: openCalendar,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: Spacing.md),
                        child: _HomeHeaderActionButton(
                          key: const ValueKey('home-profile-button'),
                          tooltip: state.pendingJoinRequests > 0
                              ? AppLocalizations.of(context)!
                                  .homeProfilePendingRequests(
                                  state.pendingJoinRequests,
                                )
                              : AppLocalizations.of(context)!.uiProfile,
                          icon: Icons.account_circle_outlined,
                          badgeCount: state.pendingJoinRequests,
                          onPressed: () => _openProfileSettings(context),
                        ),
                      ),
                    ],
                  ),
                  // Hero and bento share one sliver so the bento grid paints
                  // over the parallax band as it lags behind the scroll (the
                  // viewport paints earlier slivers on top of later ones).
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // No match left: the season is over. Trainings often
                        // keep going, so the next one sits in a compact card.
                        if (!showMatchBand) ...[
                          _SeasonEndHero(
                            state: state,
                            currentUser: currentUser,
                          ),
                          if (nextMatch != null && nextMatch.isTraining)
                            _NextTrainingCard(
                              training: nextMatch,
                              currentUser: currentUser,
                            ),
                        ] else ...[
                          _HeroMatchCarousel(
                            matches: upcomingMatches,
                            fallbackMatch: nextMatch,
                            currentUser: currentUser,
                          ),
                          // A played match drops out of the hero after a day.
                          // Its result can still be entered from here.
                          if (currentUser.canManageTeam &&
                              overdueResults.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                Spacing.md,
                                Spacing.md,
                                Spacing.md,
                                0,
                              ),
                              child: MissingResultCard(
                                match: overdueResults.first,
                                otherMissing: overdueResults.length - 1,
                                onEnterResult: () {
                                  AppAnalytics.logEvent(
                                    'home_missing_result_entry_opened',
                                  );
                                  _enterHomeMatchResult(
                                    context,
                                    overdueResults.first,
                                  );
                                },
                              ),
                            ),
                        ],
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            Spacing.md,
                            Spacing.md,
                            Spacing.md,
                            0,
                          ),
                          child: _BentoGrid(
                            currentUser: currentUser,
                            latestMatch: latestMatch,
                            standings: state.dbuStandings,
                            statistics: state.statistics,
                            fineBox: state.fineBox,
                          ),
                        ),
                        if (kDebugMode)
                          const Padding(
                            padding: EdgeInsets.fromLTRB(
                              Spacing.md,
                              Spacing.md,
                              Spacing.md,
                              0,
                            ),
                            child: DbuImportSimulationButton(),
                          ),
                      ],
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: mainTabBottomContentPadding(context),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Android draws the page behind a see-through status bar, so scrolled content
/// would mix with the clock and icons. This fades it out there.
class _StatusBarBackdrop extends StatelessWidget {
  final Widget child;

  const _StatusBarBackdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform != TargetPlatform.android) return child;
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

/// What home shows once nothing is left on the schedule, in order: enter the
/// missing result, then the season's Wrapped, then the season-over/import.
class _SeasonEndHero extends StatelessWidget {
  final HomeState state;
  final UserDetails currentUser;

  const _SeasonEndHero({required this.state, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final teamId = currentUser.teamDetails?.id ?? 0;
    final missing = matchesMissingResult(state.matches, DateTime.now());
    if (missing.isNotEmpty) {
      return MissingResultHero(
        match: missing.first,
        otherMissing: missing.length - 1,
        canEnterResult: currentUser.canManageTeam,
        onEnterResult: () {
          AppAnalytics.logEvent('season_end_result_entry_opened');
          _enterHomeMatchResult(context, missing.first);
        },
      );
    }

    final wrapped = state.seasonWrapped;
    if (wrapped == null && state.isLoadingSeasonWrapped) {
      return const SizedBox(
        height: 240,
        child: Center(child: AppSpinner.large()),
      );
    }

    final hasWrapped = wrapped != null && wrapped.available;
    void openWrapped() {
      context.read<HomeCubit>().markSeasonWrappedSeen(teamId);
      SeasonWrappedPage.open(
        context,
        wrapped: wrapped!,
        teamId: teamId,
        currentUserId: currentUser.id,
        canCustomize: currentUser.canManageTeam,
      ).then((_) {
        // A team leader may have changed the categories inside the story.
        if (context.mounted && currentUser.canManageTeam) {
          context.read<HomeCubit>().loadSeasonWrapped(teamId);
        }
      });
    }

    if (hasWrapped && state.hasSeenSeasonWrapped == false) {
      return SeasonWrappedTeaser(
        onOpen: openWrapped,
        onSkip: () {
          AppAnalytics.logEvent('season_wrapped_skipped');
          context.read<HomeCubit>().markSeasonWrappedSeen(teamId);
        },
      );
    }

    return SeasonOverHero(
      matches: state.matches,
      currentUser: currentUser,
      outlook: state.seasonOutlook,
      isChecking: state.isCheckingSeasonOutlook,
      onOpenWrapped: hasWrapped ? openWrapped : null,
    );
  }
}

/// The next training while the season-end hero has the top spot: when, where
/// and the usual yes/no, so players can still sign up from home.
class _NextTrainingCard extends StatelessWidget {
  final MatchDetails training;
  final UserDetails currentUser;

  const _NextTrainingCard({required this.training, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final textStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final category = training.category?.trim() ?? '';
    final details = [
      '${_matchDate(training.date)} · ${_matchTime(training.date)}',
      if (training.location.isNotEmpty) training.location,
    ].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.lg,
        Spacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeBentoSectionTitle(title: l10n.homeNextTraining),
          const SizedBox(height: Spacing.sm),
          HomeBentoCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  key: const ValueKey('home_next_training'),
                  onTap: () => _openMatch(context, training, 'home_training'),
                  borderRadius: BorderRadius.circular(
                    HomeBentoCard.cardRadius,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Spacing.md,
                      Spacing.md,
                      Spacing.md,
                      Spacing.xs,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: colors.lightSky95,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.fitness_center,
                            color: colors.sky,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: Spacing.itemGap),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.isEmpty
                                    ? l10n.eventTraining
                                    : category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textStyles.subtitle2.copyWith(
                                  color: colors.dirt,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                details,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textStyles.body3.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: colors.grey4),
                      ],
                    ),
                  ),
                ),
                HomeMatchResponseCard(
                  match: training,
                  currentUser: currentUser,
                ),
                const SizedBox(height: Spacing.xs),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Played matches (kickoff plus two hours ago) still missing a final score,
/// most recent first. The Season Wrapped waits for these.
@visibleForTesting
List<MatchDetails> matchesMissingResult(
  List<MatchDetails> matches,
  DateTime now,
) {
  final cutoff = now.subtract(const Duration(hours: 2));
  return matches
      .where((m) => m.isMatch && !m.hasFinalScore && m.date.isBefore(cutoff))
      .toList()
    ..sort((a, b) => b.date.compareTo(a.date));
}

class _HeroSection extends StatelessWidget {
  final MatchDetails? nextMatch;

  const _HeroSection({
    required this.nextMatch,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final countdownLabel = nextMatch == null
        ? AppLocalizations.of(context)!.uiNoUpcomingMatch
        : nextMatch!.isTraining
            ? l10n.homeTrainingCountdownLabel
            : l10n.homeMatchCountdownLabel;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        0,
        Spacing.md,
        Spacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: Spacing.sm),
          Text(
            countdownLabel,
            style: appTextStyles.caption2.copyWith(
              color: appColors.dirt,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    height: 38,
                    child: _HeroCountdown(
                      target: nextMatch?.date,
                      selectionKey: nextMatch?.id,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeHeaderActionButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  /// Shows an orange count badge when above zero.
  final int badgeCount;

  const _HomeHeaderActionButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(_homeHeaderActionSize),
        minimumSize: const Size.square(_homeHeaderActionSize),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Badge(
        isLabelVisible: badgeCount > 0,
        backgroundColor: appColors.sunset,
        textColor: appColors.dirt,
        label: Text(
          badgeCount > 9 ? '9+' : '$badgeCount',
          key: const ValueKey('home-profile-badge'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        child: Icon(
          icon,
          color: appColors.dirt,
        ),
      ),
    );
  }
}

class _HeroCountdown extends StatefulWidget {
  final DateTime? target;
  final Object? selectionKey;

  const _HeroCountdown({
    required this.target,
    required this.selectionKey,
  });

  @override
  State<_HeroCountdown> createState() => _HeroCountdownState();
}

class _HeroCountdownState extends State<_HeroCountdown> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calculateRemaining();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant _HeroCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target ||
        oldWidget.selectionKey != widget.selectionKey) {
      _remaining = _calculateRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration _calculateRemaining() {
    final target = widget.target;
    if (target == null) return Duration.zero;
    final remaining = target.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _remaining = _calculateRemaining());
  }

  @override
  Widget build(BuildContext context) {
    final styles = _displayStyle(context).copyWith(
      color: AppColors.of(context).dirt,
      fontSize: 32,
      height: 0.98,
    );

    if (widget.target == null) {
      return Text(
        AppLocalizations.of(context)!.uiTheScheduleIsBeingUpdated,
        style: styles.copyWith(fontSize: 30),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _HeroCountdownPart(
          value: _remaining.inDays,
          suffix: 'd',
          style: styles,
        ),
        const SizedBox(width: 24),
        _HeroCountdownPart(
          value: _remaining.inHours % 24,
          suffix: AppLocalizations.of(context)!.homeCountdownHourUnit,
          style: styles,
        ),
        const SizedBox(width: 24),
        _HeroCountdownPart(
          value: _remaining.inMinutes % 60,
          suffix: 'm',
          style: styles,
        ),
      ],
    );
  }
}

class _HeroCountdownPart extends StatelessWidget {
  final int value;
  final String suffix;
  final TextStyle style;

  const _HeroCountdownPart({
    required this.value,
    required this.suffix,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return SizedBox(
      height: 36,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ClipRect(
            child: AnimatedFlipCounter(
              value: value,
              wholeDigits: 2,
              duration: const Duration(milliseconds: 300),
              transitionType: CounterTransitionType.roll,
              increasingColor: appColors.primary,
              decreasingColor: appColors.error,
              colorFadeDuration: const Duration(milliseconds: 500),
              textStyle: style,
              useTabularFigures: true,
            ),
          ),
          const SizedBox(width: 2),
          Text(
            suffix,
            style: style.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMatchCarousel extends StatefulWidget {
  final List<MatchDetails> matches;
  final MatchDetails? fallbackMatch;
  final UserDetails currentUser;

  const _HeroMatchCarousel({
    required this.matches,
    required this.fallbackMatch,
    required this.currentUser,
  });

  @override
  State<_HeroMatchCarousel> createState() => _HeroMatchCarouselState();
}

class _HeroMatchCarouselState extends State<_HeroMatchCarousel> {
  static const double _animationSlack = 0;
  static const double _viewportFraction = 1;

  late final PageController _controller;
  int _currentIndex = 0;

  List<MatchDetails?> get _pages {
    if (widget.matches.isNotEmpty) return widget.matches;
    return <MatchDetails?>[widget.fallbackMatch];
  }

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: _viewportFraction);
  }

  @override
  void didUpdateWidget(covariant _HeroMatchCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pageCount = _pages.length;
    if (_currentIndex >= pageCount) {
      _currentIndex = math.max(0, pageCount - 1);
      if (_controller.hasClients) {
        _controller.jumpToPage(_currentIndex);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    return ColoredBox(
      color: AppColors.transparent,
      child: Column(
        children: [
          _HeroSection(
            nextMatch: pages[_currentIndex],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Stack(
              children: [
                ...List.generate(
                  pages.length,
                  (index) => Opacity(
                    opacity: 0,
                    child: IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.md,
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: _viewportFraction,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: _animationSlack,
                            ),
                            child: _HeroTeamPanel(
                              match: pages[index],
                              currentUser: widget.currentUser,
                              titleOverride: _heroPanelTitle(
                                pages[index],
                                isFirst: index == 0,
                              ),
                              enableLogoHeroes: false,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Spacing.md,
                    ),
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: pages.length,
                      padEnds: false,
                      clipBehavior: Clip.none,
                      allowImplicitScrolling: true,
                      onPageChanged: (index) {
                        setState(() => _currentIndex = index);
                      },
                      itemBuilder: (context, index) {
                        return AnimatedBuilder(
                          animation: _controller,
                          child: _HeroTeamPanel(
                            match: pages[index],
                            currentUser: widget.currentUser,
                            titleOverride: _heroPanelTitle(
                              pages[index],
                              isFirst: index == 0,
                            ),
                            logoHeroSource: 'home_hero',
                          ),
                          builder: (context, child) {
                            var page = _currentIndex.toDouble();
                            if (_controller.hasClients &&
                                _controller.position.haveDimensions) {
                              page = _controller.page ?? page;
                            }

                            final distance =
                                (page - index).abs().clamp(0.0, 1.0);
                            final eased = Curves.easeOutCubic.transform(
                              1 - distance,
                            );
                            final scale = 0.95 + (0.05 * eased);
                            final translateY = 14 * (1 - eased);

                            return Transform.translate(
                              offset: Offset(0, translateY),
                              child: Transform.scale(
                                scale: scale,
                                alignment: Alignment.topCenter,
                                child: Opacity(
                                  opacity: 0.72 + (0.28 * eased),
                                  child: child,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (pages.length > 1) ...[
            const SizedBox(height: Spacing.sm),
            HomeCarouselIndicator(
              count: pages.length,
              controller: _controller,
            ),
          ],
        ],
      ),
    );
  }

  String? _heroPanelTitle(MatchDetails? match, {required bool isFirst}) {
    if (match == null || match.hasMatchBeenPlayed || isFirst) return null;
    return _matchDate(match.date);
  }
}

class _HeroTeamPanel extends StatelessWidget {
  final MatchDetails? match;
  final UserDetails currentUser;
  final String? titleOverride;
  final bool enableLogoHeroes;
  final String? logoHeroSource;

  const _HeroTeamPanel({
    required this.match,
    required this.currentUser,
    this.titleOverride,
    this.enableLogoHeroes = true,
    this.logoHeroSource,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final match = this.match;
    final isTraining = match?.isTraining == true;
    final heroHeaderTextColor = appColors.dirt;
    final heroHeaderAccentColor =
        isTraining ? appColors.primary : appColors.dirt;
    final homeTeam = match?.homeTeam ??
        currentUser.teamDetails?.title ??
        AppLocalizations.of(context)!.uiTeam;
    final awayTeam =
        match?.awayTeam ?? AppLocalizations.of(context)!.uiOpponent;
    final ownTeamName = currentUser.teamDetails?.title;
    final ownTeamLogo = currentUser.teamDetails?.logoDesign;
    final title = titleOverride ??
        (match == null
            ? AppLocalizations.of(context)!.uiNoMatch
            : _matchDate(match.date));
    final heroRadius = BorderRadius.circular(HomeBentoCard.cardRadius);
    final cardHeroTag = match == null || !enableLogoHeroes
        ? null
        : _matchHeroTag(match, logoHeroSource ?? 'home_hero');

    return LayoutBuilder(
      builder: (context, constraints) {
        final pinDetailsToBottom =
            match != null && constraints.hasBoundedHeight;
        // Once the result reminder is due, the whole card asks the team's
        // leaders for the result instead of opening the match, so it gets
        // entered.
        final promptForResult = match != null &&
            currentUser.canManageTeam &&
            match.shouldPromptForResultAt(DateTime.now());
        final openDetails = match == null
            ? null
            : promptForResult
                ? () => _enterHomeMatchResult(context, match)
                : () => _openMatch(context, match, 'home_hero');

        return Material(
          type: MaterialType.transparency,
          borderRadius: heroRadius,
          child: InkWell(
            onTap: openDetails,
            borderRadius: heroRadius,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(
                0,
                0,
                0,
                Spacing.md,
              ),
              decoration: BoxDecoration(
                color: appColors.white,
                borderRadius: heroRadius,
                boxShadow: [
                  BoxShadow(
                    color: appColors.black.withValues(alpha: 0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                  BoxShadow(
                    color: appColors.black.withValues(alpha: 0.07),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  CustomPaint(
                    // Only the teams header is the mint pitch, with the
                    // halfway line running down behind the "VS" circle.
                    painter: isTraining
                        ? null
                        : _MatchHeaderPitchPainter(
                            surfaceColor: appColors.matchHeroSurface,
                            lineColor: appColors.matchHeroMarking,
                            radius: HomeBentoCard.cardRadius,
                          ),
                    child: Stack(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: isTraining
                              ? const EdgeInsets.fromLTRB(
                                  Spacing.md,
                                  14,
                                  Spacing.md,
                                  14,
                                )
                              : const EdgeInsets.fromLTRB(
                                  Spacing.md,
                                  14,
                                  Spacing.md,
                                  14,
                                ),
                          // Trainings keep their sky block; the match header's
                          // mint comes from the painter above.
                          decoration: isTraining
                              ? BoxDecoration(
                                  color: appColors.lightSky65,
                                  borderRadius: heroRadius,
                                )
                              : null,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: appTextStyles.caption.copyWith(
                                        color: heroHeaderTextColor,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (match != null &&
                                      currentUser.canManageTeam)
                                    MatchResultReminderButton(
                                      match: match,
                                      backgroundColor: appColors.sunset,
                                      onPressed: () =>
                                          _enterHomeMatchResult(context, match),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (isTraining)
                                _TrainingHeroEventContent(
                                  category: match?.category,
                                  colors: appColors,
                                  textStyles: appTextStyles,
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0),
                                  // Top-aligned so a wrapped name does not push
                                  // its badge out of line with the other one.
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Center(
                                          child: TeamBadgeLabel(
                                            teamName: homeTeam,
                                            teamId: stableTeamSeed(homeTeam),
                                            logoDesign: ownTeamName != null &&
                                                    teamNamesMatch(
                                                        homeTeam, ownTeamName)
                                                ? ownTeamLogo
                                                : null,
                                            heroTag: cardHeroTag == null
                                                ? null
                                                : MatchHeroCard.logoHeroTag(
                                                    cardHeroTag,
                                                    TeamSide.home,
                                                  ),
                                            width: 86,
                                            radius: 22,
                                            labelMaxLines: 2,
                                            labelStyle:
                                                appTextStyles.caption.copyWith(
                                              color: heroHeaderTextColor,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Room for the centre circle, which the
                                      // header pitch paints in its middle.
                                      const SizedBox(width: 54),
                                      Expanded(
                                        child: Center(
                                          child: TeamBadgeLabel(
                                            teamName: awayTeam,
                                            teamId: stableTeamSeed(awayTeam),
                                            logoDesign: ownTeamName != null &&
                                                    teamNamesMatch(
                                                        awayTeam, ownTeamName)
                                                ? ownTeamLogo
                                                : null,
                                            heroTag: cardHeroTag == null
                                                ? null
                                                : MatchHeroCard.logoHeroTag(
                                                    cardHeroTag,
                                                    TeamSide.away,
                                                  ),
                                            width: 86,
                                            radius: 22,
                                            labelMaxLines: 2,
                                            labelStyle:
                                                appTextStyles.caption.copyWith(
                                              color: heroHeaderTextColor,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (match == null)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(top: Spacing.md),
                                  child: Text(
                                    AppLocalizations.of(context)!
                                        .uiNoMatchPlanned,
                                    style: appTextStyles.buttonSmall.copyWith(
                                      color: heroHeaderAccentColor,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                )
                            ],
                          ),
                        ),
                        if (!isTraining)
                          // "VS" sits in the centre circle, in the middle of
                          // the pitch rather than in line with the badges.
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Center(
                                child: Text(
                                  'VS',
                                  style: appTextStyles.subtitle2.copyWith(
                                    color: appColors.successForeground,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (match != null) ...[
                    const SizedBox(height: Spacing.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.md,
                      ),
                      child: _MatchInfoList(
                        match: match,
                        onOpenNavigation: match.location.isEmpty
                            ? null
                            : () => _openNavigation(match),
                      ),
                    ),
                    const SizedBox(height: Spacing.md),
                    Divider(
                      color: appColors.grey3.withValues(alpha: 0.5),
                      height: 1,
                    ),
                    const SizedBox(height: Spacing.sm),
                    HomeMatchResponseCard(
                      match: match,
                      currentUser: currentUser,
                    ),
                    if (pinDetailsToBottom) const Spacer()
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The match header of the hero card: a mint pitch, rounded at the top to
/// follow the card, square at the bottom where the white info starts, with
/// the halfway line and centre circle exactly in its middle.
class _MatchHeaderPitchPainter extends CustomPainter {
  static const double centreCircleRadius = 32;

  final Color surfaceColor;
  final Color lineColor;
  final double radius;

  const _MatchHeaderPitchPainter({
    required this.surfaceColor,
    required this.lineColor,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final corner = Radius.circular(radius);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Offset.zero & size,
        topLeft: corner,
        topRight: corner,
      ),
      Paint()..color = surfaceColor,
    );
    final centre = size.center(Offset.zero);
    final line = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(centre.dx, 0),
      Offset(centre.dx, size.height),
      line,
    );
    // Filled with the mint so the halfway line stops at the circle and
    // the "VS" on top stays clean.
    canvas.drawCircle(
        centre, centreCircleRadius, Paint()..color = surfaceColor);
    canvas.drawCircle(centre, centreCircleRadius, line);
  }

  @override
  bool shouldRepaint(_MatchHeaderPitchPainter oldDelegate) =>
      oldDelegate.surfaceColor != surfaceColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.radius != radius;
}

class _TrainingHeroEventContent extends StatelessWidget {
  final String? category;
  final AppColors colors;
  final AppTextStyles textStyles;

  const _TrainingHeroEventContent({
    this.category,
    required this.colors,
    required this.textStyles,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        Icon(Icons.fitness_center, color: colors.sky, size: 32),
        const SizedBox(height: Spacing.sm),
        Text(
          l10n.eventTraining,
          style: textStyles.h5.copyWith(
            color: colors.dirt,
            fontWeight: FontWeight.w900,
          ),
        ),
        if (category?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 4),
          Text(
            category!.trim(),
            style: textStyles.body3.copyWith(color: colors.grey5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

class _MatchInfoList extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback? onOpenNavigation;

  const _MatchInfoList({
    required this.match,
    required this.onOpenNavigation,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final l10n = AppLocalizations.of(context)!;
    final meetingTime = match.meetingTime;
    final location = match.location.isEmpty
        ? AppLocalizations.of(context)!.uiNoLocation
        : match.location;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _MatchInfoListRow(
          icon: Icons.schedule_outlined,
          iconColor: appColors.sky,
          label: match.isTraining
              ? l10n.eventTrainingTime
              : AppLocalizations.of(context)!.matchTimelineKickoff,
          value: _matchTime(match.date),
          valueColor: AppColors.of(context).textPrimary,
        ),
        if (!match.isTraining) ...[
          const _MatchInfoDivider(),
          _MatchInfoListRow(
            icon: Icons.access_time,
            iconColor: appColors.sunset,
            label: AppLocalizations.of(context)!.uiMeetingTime,
            value: meetingTime == null ? '--:--' : _clockTime(meetingTime),
            valueColor: meetingTime == null
                ? AppColors.of(context).grey4
                : AppColors.of(context).textPrimary,
          ),
        ],
        const _MatchInfoDivider(),
        _MatchInfoListRow(
          icon: Icons.location_on_outlined,
          iconColor: appColors.error,
          label: location,
          actionLabel: AppLocalizations.of(context)!.uiMap,
          onAction: onOpenNavigation,
        ),
      ],
    );
  }
}

class _MatchInfoListRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? value;
  final Color? valueColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MatchInfoListRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.value,
    this.valueColor,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final actionLabel = this.actionLabel;
    final value = this.value;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 22),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: appTextStyles.body3.copyWith(
                color: AppColors.of(context).textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: Spacing.md),
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: EdgeInsets.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: AppColors.of(context).primary,
              ),
              child: Text(
                actionLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: appTextStyles.body4.copyWith(
                  color: AppColors.of(context).primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else if (value != null)
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: appTextStyles.subtitle2.copyWith(
                color: valueColor ?? AppColors.of(context).textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _MatchInfoDivider extends StatelessWidget {
  const _MatchInfoDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppColors.of(context).divider,
      ),
    );
  }
}

class HomeMatchResponseCard extends StatelessWidget {
  final MatchDetails match;
  final UserDetails currentUser;

  const HomeMatchResponseCard({
    required this.match,
    required this.currentUser,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final state = context.watch<HomeCubit>().state;
    final isRegistering = state.isRegisteringForNextMatch;

    void register() {
      AppAnalytics.logEvent(
        'match_registered',
        parameters: {'source': 'home_next_match'},
      );
      final teamId = currentUser.teamDetails?.id ?? 0;
      context.read<HomeCubit>().registerForMatch(match.id, teamId);
    }

    void decline() {
      AppAnalytics.logEvent(
        'match_declined',
        parameters: {'source': 'home_next_match'},
      );
      final teamId = currentUser.teamDetails?.id ?? 0;
      context.read<HomeCubit>().declineMatch(match.id, teamId);
    }

    final l10n = AppLocalizations.of(context)!;
    // The same status as on the match page: when the coach picks the team a
    // player is available until they are selected, never just "signed up".
    final coachPicks = match.coachPicksTeam;
    final status = matchRsvpStatusFor(match, currentUser.id);
    // The same count as on the match page. Who is picked from the squad stays
    // hidden from players until the lineup is shown.
    final selected = match.selectedCount ?? 0;
    final showSelected = selected > 0 &&
        (!match.usesSquadSelection ||
            currentUser.canManageTeam ||
            match.lineupVisible);
    final signups = _MatchSignupSummary(
      count: !coachPicks
          ? match.registeredCount
          : showSelected
              ? selected + (match.externalPlayerCount ?? 0)
              : match.availableCount,
      label: !coachPicks
          ? l10n.uiRegistered2
          : showSelected
              ? l10n.homeSignupsSelected
              : match.availableCount == null
                  ? l10n.matchSquadTabLabel
                  : l10n.homeSignupsAvailable,
      onTap: () => _openMatch(
        context,
        match,
        'home_signups',
        segment: MatchDetailSegment.attendance,
      ),
    );

    // A leader who does not play matches is not asked whether they can come.
    if (match.isMatch && !currentUser.playsMatches) {
      return Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md, vertical: Spacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.homeNotPlayingHint,
                key: const ValueKey('match_response_not_playing'),
                style: appTextStyles.body3.copyWith(
                  color: appColors.dirt,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: Spacing.sm),
            signups,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: Spacing.md, vertical: Spacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: status.isAnswered
                    ? AttendanceResponseDropdown(
                        currentResponse: status != MatchRsvpStatus.declined,
                        statusLabel: status.label(l10n, coachPicks: coachPicks),
                        tone: status.tone,
                        coachPicks: coachPicks,
                        isSaving: isRegistering,
                        onAccept: register,
                        onDecline: decline,
                        statusKey: const ValueKey('match_response_status'),
                      )
                    : Text(
                        status.isAvailable
                            ? l10n.matchSquadAvailableTitle
                            : coachPicks
                                ? l10n.matchRsvpAvailabilityQuestion
                                : l10n.homeAttendanceQuestion,
                        style: appTextStyles.body3.copyWith(
                            color: appColors.dirt,
                            fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: Spacing.sm),
              signups,
            ],
          ),
          if (status.isAvailable) ...[
            const SizedBox(height: Spacing.sm),
            _KopaChoiceButton(
              key: const ValueKey('match_response_decline'),
              label: l10n.matchSquadWithdraw,
              icon: Icons.close,
              outlined: true,
              destructive: true,
              onPressed: isRegistering ? null : decline,
            ),
          ] else if (!status.isAnswered) ...[
            const SizedBox(height: Spacing.sm),
            Row(
              children: [
                Expanded(
                  child: _KopaChoiceButton(
                    key: const ValueKey('match_response_decline'),
                    label: l10n.homeAttendanceNo,
                    icon: Icons.close,
                    outlined: true,
                    destructive: true,
                    onPressed: isRegistering ? null : decline,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: _KopaChoiceButton(
                    key: const ValueKey('match_response_accept'),
                    label: isRegistering
                        ? l10n.homeAttendanceSaving
                        : coachPicks
                            ? l10n.matchRsvpAvailableAccept
                            : l10n.homeAttendanceYes,
                    icon: Icons.how_to_reg,
                    onPressed: isRegistering ? null : register,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _KopaChoiceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool outlined;

  /// Saying no: red instead of the brand colour.
  final bool destructive;

  const _KopaChoiceButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.outlined = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final enabled = onPressed != null;
    final accent = destructive ? appColors.error : appColors.primary;
    final backgroundColor = outlined ? appColors.white : accent;
    final foregroundColor = outlined
        ? (destructive ? appColors.errorForeground : appColors.primary)
        : appColors.white;

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
              border: Border.all(
                color: accent,
                width: outlined ? 1.5 : 0,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: foregroundColor, size: 18),
                const SizedBox(width: Spacing.sm),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: appTextStyles.buttonSmall.copyWith(
                      color: foregroundColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "7 signed up" on the next match. Tapping it opens the list of who.
class _MatchSignupSummary extends StatelessWidget {
  /// Null when the server does not say, then only [label] is shown.
  final int? count;

  /// What the count is of: signed up, available or selected.
  final String label;
  final VoidCallback onTap;

  const _MatchSignupSummary({
    required this.count,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;

    final radius = BorderRadius.circular(12);

    return Semantics(
      button: true,
      child: Material(
        color: appColors.white.withValues(alpha: 0.58),
        borderRadius: radius,
        child: InkWell(
          key: const ValueKey('home-match-signups'),
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Spacing.sm,
              Spacing.xs,
              Spacing.xs,
              Spacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.groups_2_outlined,
                  size: 16,
                  color: appColors.primary,
                ),
                const SizedBox(width: Spacing.xs),
                if (count != null) ...[
                  Text(
                    '$count',
                    style: appTextStyles.subtitle2.copyWith(
                      color: appColors.dirt,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 3),
                ],
                Text(
                  label,
                  style: appTextStyles.caption3.copyWith(
                    color: appColors.grey5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: appColors.grey5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BentoGrid extends StatelessWidget {
  final UserDetails currentUser;
  final MatchDetails? latestMatch;
  final DbuStandings? standings;
  final StatisticsResponse? statistics;
  final FineBoxDetails? fineBox;

  const _BentoGrid({
    required this.currentUser,
    required this.latestMatch,
    required this.standings,
    required this.statistics,
    required this.fineBox,
  });

  @override
  Widget build(BuildContext context) {
    final featureFlags = context.watch<AppFeatureFlags>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (latestMatch != null) ...[
          HomeBentoSectionTitle(
              title: AppLocalizations.of(context)!.uiLatestMatch),
          const SizedBox(height: Spacing.sm),
          HomeLatestResultCard(
            match: latestMatch,
            currentUser: currentUser,
            onOpenMatch: (match) => _openMatch(context, match, 'home_latest'),
            matchHeroTag: _matchHeroTag,
          ),
          const SizedBox(height: Spacing.lg),
        ],
        HomeBentoSectionTitle(title: AppLocalizations.of(context)!.uiStandings),
        const SizedBox(height: Spacing.sm),
        StandingsPreviewCard(
          standings: standings,
          currentUser: currentUser,
        ),
        if (featureFlags.showStatistics) ...[
          const SizedBox(height: Spacing.lg),
          HomeBentoSectionTitle(
            title: AppLocalizations.of(context)!.uiStatistics,
            onAction: () => _openStatistics(context),
          ),
          const SizedBox(height: Spacing.sm),
          HomeStatisticsStrip(
            stats: statistics,
            currentUser: currentUser,
          ),
        ],
        if (featureFlags.showFineBox) ...[
          const SizedBox(height: Spacing.lg),
          HomeBentoSectionTitle(
            title: AppLocalizations.of(context)!.navFineBox,
            onAction: () => _openFineBox(context),
          ),
          const SizedBox(height: Spacing.sm),
          HomeFineBoxCard(
            fineBox: fineBox,
            currentUser: currentUser,
            onOpenFineBox: () => _openFineBox(context),
          ),
        ],
        const SizedBox(height: Spacing.sm),
      ],
    );
  }
}

List<MatchDetails> _upcomingMatches(HomeState state) {
  final now = DateTime.now();
  final matches = state.matches
      .where(
        (match) =>
            !match.hasMatchBeenPlayed &&
            match.date.isAfter(now.subtract(const Duration(days: 1))),
      )
      .map(
        (match) => match.id == state.nextMatch?.id ? state.nextMatch! : match,
      )
      .toList()
    ..sort((a, b) => a.date.compareTo(b.date));

  if (matches.isEmpty && state.nextMatch != null) {
    return [state.nextMatch!];
  }
  return matches;
}

List<MatchDetails> _playedMatches(HomeState state) {
  return state.matches.where((match) => match.hasMatchBeenPlayed).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
}

Future<void> _enterHomeMatchResult(
  BuildContext context,
  MatchDetails match,
) async {
  final score = await showMatchScoreSheet(
    context: context,
    homeTeam: match.homeTeam,
    awayTeam: match.awayTeam,
    homeScore: match.homeTeamScore,
    awayScore: match.awayTeamScore,
    onSave: (home, away) =>
        MatchRepository.updateMatchScore(match.id, home, away),
  );

  if (score == null) return;

  // Saving publishes the result; the home and statistics cubits refresh.
  AppAnalytics.logEvent('match_score_updated');
}

String _matchDate(DateTime date) {
  return DateHelper.getFormattedMatchDate(date);
}

String _matchTime(DateTime date) {
  return DateHelper.getFormattedTime(date);
}

String _clockTime(DateTime date) {
  return '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
}

TextStyle _displayStyle(BuildContext context) {
  final appTextStyles =
      Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
  return appTextStyles.h2.copyWith(
    fontWeight: FontWeight.w700,
  );
}

/// Opens the match, on [segment] when the tap asked for a specific tab.
Future<void> _openMatch(
  BuildContext context,
  MatchDetails match,
  String source, {
  MatchDetailSegment segment = MatchDetailSegment.overview,
}) async {
  AppAnalytics.logEvent('match_opened', parameters: {'source': source});
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => MatchDetailsPage(
        matchId: match.id,
        initialMatch: match,
        heroTag: _matchHeroTag(match, source),
        showBottomNavigationBar: false,
        initialSegment: segment,
      ),
    ),
  );

  if (!context.mounted) return;

  final teamId = context.read<AuthCubit>().state.user?.teamDetails?.id;
  if (teamId == null) return;

  await context.read<HomeCubit>().fetchDashboardData(
        teamId,
        showLoading: false,
        forceRefresh: true,
      );
}

String _matchHeroTag(MatchDetails match, String source) {
  return 'home-match-${match.id}-$source';
}

void _openFineBox(BuildContext context) {
  AppAnalytics.logEvent('fine_box_opened');
  context.go(AppRouter.fineBox);
}

Future<void> _openProfileSettings(BuildContext context) async {
  AppAnalytics.logEvent('profile_settings_opened');
  final home = context.read<HomeCubit>();
  await Navigator.of(context).push(
    MaterialWithModalsPageRoute(
      builder: (context) => const ProfileSettingsPage(),
    ),
  );
  // Requests may have been approved in settings.
  final teamId = context.mounted
      ? context.read<AuthCubit>().state.user?.teamDetails?.id
      : null;
  if (teamId != null) await home.loadPendingJoinRequests(teamId);
}

void _openStatistics(BuildContext context) {
  AppAnalytics.logEvent('statistics_opened');
  context.go(AppRouter.statistics);
}

Future<void> _openNavigation(MatchDetails match) async {
  final query = Uri.encodeComponent(match.location);
  final uri =
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}
