import 'dart:math' as math;

import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/button/tab_bar_add_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/page/in_form/in_form_page.dart';
import 'package:kopa/page/match/match_details_page.dart';
import 'package:kopa/page/match/match_programme.dart';
import 'package:kopa/page/player_plus/player_plus_page.dart';
import 'package:kopa/page/debug/dbu_import_simulation.dart';
import 'package:kopa/page/profile/dbu_webview_page.dart';
import 'package:kopa/page/profile/profile_settings_page.dart';
import 'package:kopa/page/team/team_join_requests_page.dart';
import 'package:kopa/page/team_fines/team_fines_page.dart';
import 'package:kopa/page/statistics/statistics_page.dart';
import 'package:kopa/pages/landing_page.dart';
import 'package:kopa/pages/login_page.dart';
import 'package:kopa/pages/onboarding_page.dart';
import 'package:kopa/pages/forgot_password_page.dart';
import 'package:kopa/pages/register_page.dart';
import 'package:kopa/pages/reset_password_page.dart';
import 'package:kopa/model/password_reset_request.dart';
import 'package:kopa/navigation/android_tab_bar.dart';
import 'package:kopa/navigation/main_tab_back_scope.dart';
import 'package:kopa/tab/home_tab.dart';
import 'package:kopa/tab/profile_tab.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

abstract final class AppRouter {
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const welcome = '/welcome';
  static const home = '/';
  static const match = '/match';
  static const matchDetails = '/match/details';
  static const statistics = '/statistics';
  static const playerPlus = '/player-plus';
  static const playerPlusInForm = '/player-plus/in-form';
  static const profile = '/profile';
  static const profileSettings = '/profile/settings';
  static const fineBox = '/fine-box';
  static const dbuWebview = '/dbu-webview';
  static const teamJoinRequests = '/team-join-requests';
  static const join = '/join';
  static const onboarding = '/onboarding';

  static String matchDetailsPath(int matchId) => '$matchDetails/$matchId';

  static Widget mainNavigationBar({
    required AppFeatureFlags featureFlags,
    required int selectedIndex,
    required ValueChanged<int> onTabSelected,
  }) {
    return _MainTabNavigationBar(
      tabs: _visibleMainTabs(featureFlags),
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
    );
  }

  static String mainTabPathAt(AppFeatureFlags featureFlags, int index) {
    return _visibleMainTabs(featureFlags)[index].path;
  }

  static GoRouter create({
    required AuthCubit authCubit,
    required OnboardingCubit onboardingCubit,
    required AppFeatureFlags featureFlags,
    required Listenable refreshListenable,
    String? initialLocation,
  }) {
    final visibleMainTabs = _visibleMainTabs(featureFlags);
    final branchNavigatorKeys = List.generate(
        visibleMainTabs.length, (_) => GlobalKey<NavigatorState>());

    return GoRouter(
      initialLocation: initialLocation ?? home,
      overridePlatformDefaultLocation: initialLocation != null,
      refreshListenable: refreshListenable,
      observers: AppAnalytics.routeObservers,
      redirect: (context, state) {
        return redirectPathFor(
          path: state.uri.path,
          authState: authCubit.state,
          onboardingState: onboardingCubit.state,
        );
      },
      routes: [
        GoRoute(
          path: join,
          builder: (context, state) {
            final token = state.uri.queryParameters['team_token'];
            if (token != null) {
              onboardingCubit.handleDeepLink(
                token,
                email: state.uri.queryParameters['email'],
                name: state.uri.queryParameters['name'],
                teamId: int.tryParse(
                  state.uri.queryParameters['team_id'] ?? '',
                ),
                teamTitle: state.uri.queryParameters['team_title'],
              );
            }
            return joinEntryPageFor(authCubit.state);
          },
        ),
        GoRoute(
          path: dbuWebview,
          builder: (context, state) => DbuWebviewPage(
            operation: state.extra is DbuWebviewOperation
                ? state.extra! as DbuWebviewOperation
                : DbuWebviewOperation.fullImport,
            fixture: state.extra is DbuWebviewFixture
                ? state.extra! as DbuWebviewFixture
                : null,
          ),
        ),
        GoRoute(
          path: teamJoinRequests,
          builder: (context, state) => const TeamJoinRequestsPage(),
        ),
        GoRoute(
          path: profileSettings,
          builder: (context, state) => const ProfileSettingsPage(),
        ),
        GoRoute(
          path: '$matchDetails/:matchId',
          builder: (context, state) {
            final matchId = int.tryParse(
              state.pathParameters['matchId'] ?? '',
            );

            if (matchId == null) {
              return const MatchProgrammePage();
            }

            return MatchDetailsPage(matchId: matchId);
          },
        ),
        GoRoute(
          path: onboarding,
          builder: (context, state) => const OnboardingPage(),
        ),
        GoRoute(
          path: playerPlus,
          builder: (context, state) => const PlayerPlusPage(),
        ),
        GoRoute(
          path: '$playerPlus/in-form',
          builder: (context, state) => const InFormPage(),
        ),
        GoRoute(
          path: welcome,
          builder: (context, state) => const LandingPage(),
        ),
        GoRoute(
          path: login,
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: register,
          builder: (context, state) => const RegisterPage(),
        ),
        GoRoute(
          path: forgotPassword,
          builder: (context, state) => ForgotPasswordPage(
            initialEmail: state.extra is String ? state.extra! as String : '',
          ),
        ),
        GoRoute(
          path: resetPassword,
          redirect: (_, state) =>
              state.extra is PasswordResetRequest ? null : forgotPassword,
          builder: (context, state) {
            return ResetPasswordPage(
              request: state.extra! as PasswordResetRequest,
            );
          },
        ),
        if (!featureFlags.showStatistics)
          GoRoute(
            path: statistics,
            builder: (context, state) => const StatisticsPage(),
          ),
        if (!featureFlags.showFineBox)
          GoRoute(
            path: fineBox,
            builder: (context, state) => const TeamFinesPage(),
          ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            final tabs = visibleMainTabs;
            void selectTab(int index) {
              final isCurrentTab = index == navigationShell.currentIndex;
              AppAnalytics.logEvent(
                'main_tab_selected',
                parameters: {
                  'tab_name': tabs[index].analyticsName,
                },
              );
              // The fine box tab is preloaded, so it can't log its own
              // screen view on first build; log it when it is opened.
              if (tabs[index] == _MainTab.fineBox && !isCurrentTab) {
                TeamFinesPage.logOpened();
              }
              if (isCurrentTab) {
                branchNavigatorKeys[index]
                    .currentState
                    ?.popUntil((route) => route.isFirst);
              }
              navigationShell.goBranch(
                index,
                initialLocation: isCurrentTab,
              );
            }

            // The host lets a tab page put its "+" in the iOS tab bar.
            return TabBarAddHost(
              child: Scaffold(
                backgroundColor: AppColors.of(context).background,
                extendBody: true,
                body: navigationShell,
                bottomNavigationBar: AppRouter.mainNavigationBar(
                  featureFlags: featureFlags,
                  selectedIndex: navigationShell.currentIndex,
                  onTabSelected: selectTab,
                ),
              ),
            );
          },
          branches: [
            for (int i = 0; i < visibleMainTabs.length; i++)
              StatefulShellBranch(
                navigatorKey: branchNavigatorKeys[i],
                // Build every tab in the background once the shell is up,
                // so its data is loaded before the user first opens it.
                preload: true,
                routes: [
                  GoRoute(
                    path: visibleMainTabs[i].path,
                    // Android back on a tab's root page: other tabs go to
                    // Home first, Home closes the app.
                    builder: (context, state) => MainTabBackScope(
                      isHomeTab: visibleMainTabs[i] == _MainTab.home,
                      onReturnHome: () => StatefulNavigationShell.of(context)
                          .goBranch(visibleMainTabs.indexOf(_MainTab.home)),
                      child: visibleMainTabs[i].page,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  static String? initialLocationFromPlatformRoute(String route) {
    final uri = Uri.tryParse(route);
    if (uri == null) return null;

    String? path;
    if (uri.path == join) {
      path = uri.path;
    } else if (uri.path.isEmpty) {
      if (uri.host == 'join') {
        path = join;
      }
    }
    if (path == null) return null;

    return Uri(path: path, queryParameters: uri.queryParameters).toString();
  }

  @visibleForTesting
  static String? redirectPathFor({
    required String path,
    required AuthState authState,
    OnboardingState? onboardingState,
  }) {
    final isLoggedIn = authState.status == AuthStatus.authenticated ||
        (authState.status == AuthStatus.loading && authState.user != null);
    final isLoggingIn = path == login;
    final isRegistering = path == register;
    final isForgotPassword = path == forgotPassword;
    final isResetPassword = path == resetPassword;
    final isWelcome = path == welcome;
    final isJoin = path == join;
    final isOnboarding = path == onboarding;
    final hasTeam = authState.user?.teamDetails != null;
    final hasActiveOnboardingTeam =
        isOnboarding && onboardingState?.teamId != null;
    final isWaitingForApproval =
        onboardingState?.status == OnboardingStatus.waitingApproval ||
            onboardingState?.pendingJoinRequestId != null ||
            authState.user?.onboardingState?.isWaitingApproval == true;

    if (!isLoggedIn) {
      if (isJoin ||
          isLoggingIn ||
          isRegistering ||
          isForgotPassword ||
          isResetPassword) {
        return null;
      }

      if (authState.hasAuthenticatedBefore) {
        return login;
      }

      return isWelcome ? null : welcome;
    }

    if (isLoggedIn && !hasTeam) {
      if (isWaitingForApproval) {
        return isOnboarding ? null : onboarding;
      }

      // RegisterPage itself moves a newly registered user on to onboarding.
      if (isJoin || isOnboarding || isRegistering || path == dbuWebview) {
        return null;
      }

      return onboarding;
    }

    if (isLoggedIn &&
        (isLoggingIn ||
            isRegistering ||
            isForgotPassword ||
            isResetPassword ||
            isWelcome ||
            (isOnboarding && !hasActiveOnboardingTeam))) {
      return home;
    }

    return null;
  }

  static List<_MainTab> _visibleMainTabs(AppFeatureFlags featureFlags) {
    return [
      _MainTab.home,
      _MainTab.matches,
      if (featureFlags.showStatistics) _MainTab.statistics,
      if (featureFlags.showFineBox) _MainTab.fineBox,
      _MainTab.squad,
    ];
  }

  @visibleForTesting
  static Widget joinEntryPageFor(AuthState authState) {
    final isLoggedIn = authState.status == AuthStatus.authenticated ||
        (authState.status == AuthStatus.loading && authState.user != null);

    return isLoggedIn ? const OnboardingPage() : const RegisterPage();
  }

  @visibleForTesting
  static List<String> visibleMainTabLabels(
    AppFeatureFlags featureFlags,
    AppLocalizations l10n,
  ) {
    return _visibleMainTabs(featureFlags)
        .map((tab) => tab.label(l10n))
        .toList(growable: false);
  }
}

/// Runs the on-screen page's create actions: one runs straight away,
/// several open an action sheet to pick from.
void _runAddActions(BuildContext context) {
  // Read at tap time, so a page that rebuilt since gets its newest actions.
  final add = TabBarAddScope.controllerOf(context)?.current;
  if (add == null || !add.isEnabled) return;

  if (add.actions.length == 1) {
    add.actions.single.onPressed?.call();
  } else {
    showAddActionSheet(context, label: add.label, actions: add.actions);
  }
}

class _MainTabNavigationBar extends StatelessWidget {
  final List<_MainTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const _MainTabNavigationBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (theme.platform == TargetPlatform.iOS) {
      // The page on screen can put its create actions here, at the
      // trailing end of the bar.
      final add = TabBarAddScope.entryOf(context);

      return GlassTabBar.bottom(
        selectedIndex: selectedIndex,
        onTabSelected: onTabSelected,
        settings: _iosGlassSettings(context),
        extraButton: add == null
            ? null
            : GlassTabBarExtraButton(
                icon: KeyedSubtree(
                  key: add.buttonKey,
                  child: KopaIcon(add.icon),
                ),
                label: add.label,
                iconColor: AppColors.of(context).dirt,
                onTap: () => _runAddActions(context),
              ),
        selectedIconColor: AppColors.of(context).white,
        unselectedIconColor: theme.unselectedWidgetColor,
        indicatorColor: AppColors.of(context).dirt,
        iconSize: 26,
        horizontalPadding: 16,
        spacing: 10,
        interactionGlowColor:
            AppColors.of(context).dirt.withValues(alpha: 0.12),
        tabs: [
          for (final tab in tabs)
            GlassTab(
              icon: KopaIcon(tab.icon, size: 26),
              semanticLabel: tab.label(l10n),
            ),
        ],
      );
    }

    return AndroidTabBar(
      tabs: [
        for (final tab in tabs) (icon: tab.icon, label: tab.label(l10n)),
      ],
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
    );
  }
}

/// The package's own bar glass with a stronger tint. With its default tint the
/// grey icons disappear over dark content such as the line-up pitch.
LiquidGlassSettings _iosGlassSettings(BuildContext context) {
  final colors = AppColors.of(context);
  return LiquidGlassSettings(
    thickness: 30,
    blur: 3,
    chromaticAberration: 0.3,
    lightIntensity: 0.6,
    refractiveIndex: 1.59,
    saturation: 0.7,
    ambientStrength: 1,
    lightAngle: 0.75 * math.pi,
    glassColor: colors.surface.withValues(alpha: 0.72),
  );
}

enum _MainTab {
  home,
  matches,
  statistics,
  squad,
  fineBox;

  String get path {
    return switch (this) {
      _MainTab.home => AppRouter.home,
      _MainTab.matches => AppRouter.match,
      _MainTab.statistics => AppRouter.statistics,
      _MainTab.squad => AppRouter.profile,
      _MainTab.fineBox => AppRouter.fineBox,
    };
  }

  Widget get page {
    return switch (this) {
      _MainTab.home => HomeTab(),
      _MainTab.matches => MatchProgrammePage(),
      _MainTab.statistics => const StatisticsPage(),
      _MainTab.squad => const ProfileTab(),
      _MainTab.fineBox => const TeamFinesPage(showBackButton: false),
    };
  }

  KopaIcons get icon {
    return switch (this) {
      _MainTab.home => KopaIcons.home,
      _MainTab.matches => KopaIcons.matches,
      _MainTab.statistics => KopaIcons.statistics,
      _MainTab.squad => KopaIcons.squad,
      _MainTab.fineBox => KopaIcons.coin,
    };
  }

  String label(AppLocalizations l10n) {
    return switch (this) {
      _MainTab.home => l10n.navHome,
      _MainTab.matches => l10n.navMatches,
      _MainTab.statistics => l10n.navStatistics,
      _MainTab.squad => l10n.navSquad,
      _MainTab.fineBox => l10n.navFineBox,
    };
  }

  String get analyticsName {
    return switch (this) {
      _MainTab.home => 'home',
      _MainTab.matches => 'matches',
      _MainTab.statistics => 'statistics',
      _MainTab.squad => 'squad',
      _MainTab.fineBox => 'fine_box',
    };
  }
}
