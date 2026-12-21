import 'dart:async';

import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/auth_state.dart';
import 'package:kopa/cubits/feature_flags_cubit.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/navigation/router_refresh_notifier.dart';
import 'package:kopa/navigation/notification_destination.dart';
import 'package:kopa/page/update_required/update_required_gate.dart';
import 'package:kopa/page/maintenance/maintenance_gate.dart';
import 'package:kopa/repositories/auth_repository.dart';
import 'package:kopa/repository/feature_flags_repository.dart';
import 'package:kopa/utils/crash_reporting.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/page/team_fines/mobile_pay_return_prompt.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_theme.dart';
import 'package:kopa/services/deep_link_service.dart';
import 'package:kopa/services/push_notifications_service.dart';
import 'package:kopa/utils/app_analytics.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';
import 'package:kopa/theme/app_colors.dart';

const _envFileFromDefine = String.fromEnvironment('ENV_FILE');
const _minimumSplashDuration = Duration(milliseconds: 1500);
const _splashAnimationCacheWidth = 690;
const _splashAnimationCacheHeight = 428;

void main() async {
  await CrashReporting.runAppGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    final nativeInitialLink = await DeepLinkService.getInitialLink();
    final initialLocation = AppRouter.initialLocationFromPlatformRoute(
          nativeInitialLink ?? '',
        ) ??
        AppRouter.initialLocationFromPlatformRoute(
          WidgetsBinding.instance.platformDispatcher.defaultRouteName,
        );
    runApp(KopaBootstrapApp(initialLocation: initialLocation));
  });
}

class KopaBootstrapApp extends StatefulWidget {
  const KopaBootstrapApp({super.key, this.initialLocation});

  final String? initialLocation;

  @override
  State<KopaBootstrapApp> createState() => _KopaBootstrapAppState();
}

class _KopaBootstrapAppState extends State<KopaBootstrapApp> {
  late final Future<_BootstrapResult> _bootstrapFuture;

  @override
  void initState() {
    super.initState();
    _bootstrapFuture = _bootstrapWithMinimumSplash();
  }

  Future<_BootstrapResult> _bootstrapWithMinimumSplash() async {
    final minimumSplash = Future<void>.delayed(_minimumSplashDuration);

    try {
      final result = await _bootstrap();
      await minimumSplash;
      return result;
    } catch (error, stack) {
      CrashReporting.logWebError(error, stack);
      await minimumSplash;
      rethrow;
    }
  }

  Future<_BootstrapResult> _bootstrap() async {
    final envFile = _envFileFromDefine.isNotEmpty
        ? _envFileFromDefine
        : (kReleaseMode ? '.env.deploy' : '.env.local');
    await dotenv.load(fileName: envFile);

    if (!kIsWeb) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }

    await _runOptionalBootstrapTask(
      'crash_reporting',
      CrashReporting.initialize,
    );

    final optionalBootstrapTasks = <Future<void>>[
      _runOptionalBootstrapTask('analytics', AppAnalytics.initialize),
      _runOptionalBootstrapTask(
        'push_notifications',
        PushNotificationsService.instance.initialize,
      ),
    ];
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      optionalBootstrapTasks.add(_runOptionalBootstrapTask(
        'liquid_glass',
        LiquidGlassWidgets.initialize,
      ));
    }
    await Future.wait(optionalBootstrapTasks);

    final authRepository = ApiAuthRepository();
    final featureFlagsRepository = FeatureFlagsRepository();
    final onboardingRepository = OnboardingRepository();

    final authCubit = AuthCubit(authRepository: authRepository);
    final featureFlagsFuture = featureFlagsRepository.getFeatureFlags();
    final authInitFuture = authCubit.init();

    final featureFlags = await featureFlagsFuture;
    final featureFlagsCubit = FeatureFlagsCubit(
      repository: featureFlagsRepository,
      initialFeatureFlags: featureFlags,
    );
    final onboardingCubit = OnboardingCubit(onboardingRepository);
    final pendingMobilePaymentCubit = PendingMobilePaymentCubit();
    final restorePaymentFuture = pendingMobilePaymentCubit.restore();

    await authInitFuture;
    await restorePaymentFuture;
    final user = authCubit.state.user;
    if (user != null && user.teamDetails == null) {
      await onboardingCubit.restorePendingJoinRequest();
    }

    return _BootstrapResult(
      authRepository: authRepository,
      onboardingRepository: onboardingRepository,
      featureFlags: featureFlags,
      authCubit: authCubit,
      featureFlagsCubit: featureFlagsCubit,
      onboardingCubit: onboardingCubit,
      pendingMobilePaymentCubit: pendingMobilePaymentCubit,
    );
  }

  Future<void> _runOptionalBootstrapTask(
    String name,
    Future<void> Function() task,
  ) async {
    try {
      await task();
    } catch (error, stack) {
      debugPrint('Optional bootstrap task failed ($name): $error');
      CrashReporting.logWebError(
        StateError('Optional bootstrap task failed ($name): $error'),
        stack,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapResult>(
      future: _bootstrapFuture,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          final result = snapshot.requireData;
          final app = KopaApp(
            authRepository: result.authRepository,
            onboardingRepository: result.onboardingRepository,
            featureFlags: result.featureFlags,
            authCubit: result.authCubit,
            featureFlagsCubit: result.featureFlagsCubit,
            onboardingCubit: result.onboardingCubit,
            pendingMobilePaymentCubit: result.pendingMobilePaymentCubit,
            initialLocation: widget.initialLocation,
          );

          return AppAnalytics.wrapApp(
            defaultTargetPlatform == TargetPlatform.iOS
                ? LiquidGlassWidgets.wrap(child: app)
                : app,
          );
        }

        if (snapshot.hasError) {
          return _SplashErrorApp(error: snapshot.error);
        }

        return const _AnimatedSplashApp();
      },
    );
  }
}

class _BootstrapResult {
  const _BootstrapResult({
    required this.authRepository,
    required this.onboardingRepository,
    required this.featureFlags,
    required this.authCubit,
    required this.featureFlagsCubit,
    required this.onboardingCubit,
    required this.pendingMobilePaymentCubit,
  });

  final AuthRepository authRepository;
  final OnboardingRepository onboardingRepository;
  final AppFeatureFlags featureFlags;
  final AuthCubit authCubit;
  final FeatureFlagsCubit featureFlagsCubit;
  final OnboardingCubit onboardingCubit;
  final PendingMobilePaymentCubit pendingMobilePaymentCubit;
}

class KopaApp extends StatefulWidget {
  final AuthRepository authRepository;
  final OnboardingRepository onboardingRepository;
  final AppFeatureFlags featureFlags;
  final AuthCubit authCubit;
  final FeatureFlagsCubit featureFlagsCubit;
  final OnboardingCubit onboardingCubit;
  final PendingMobilePaymentCubit pendingMobilePaymentCubit;
  final String? initialLocation;

  KopaApp({
    super.key,
    required this.authRepository,
    required this.onboardingRepository,
    required this.featureFlags,
    required this.authCubit,
    FeatureFlagsCubit? featureFlagsCubit,
    required this.onboardingCubit,
    PendingMobilePaymentCubit? pendingMobilePaymentCubit,
    this.initialLocation,
  })  : pendingMobilePaymentCubit =
            pendingMobilePaymentCubit ?? PendingMobilePaymentCubit(),
        featureFlagsCubit = featureFlagsCubit ??
            FeatureFlagsCubit(
              repository: FeatureFlagsRepository(),
              initialFeatureFlags: featureFlags,
            );

  @override
  State<KopaApp> createState() => _KopaAppState();
}

class _KopaAppState extends State<KopaApp> {
  late final RouterRefreshNotifier _refreshNotifier;
  late GoRouter _router;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String>? _deepLinkSubscription;

  @override
  void initState() {
    super.initState();
    _refreshNotifier = RouterRefreshNotifier(widget.authCubit.stream);
    _router = _createRouter(
      widget.featureFlagsCubit.state.featureFlags,
      initialLocation: widget.initialLocation,
    );
    widget.featureFlagsCubit.startWatching();
    PushNotificationsService.instance.setNotificationTapHandler(
      _handleNotificationTap,
    );
    _authSubscription = widget.authCubit.stream.listen(_handleAuthStateChanged);
    if (_supportsNativeDeepLinks) {
      _deepLinkSubscription =
          DeepLinkService.linkStream.listen(_handleDeepLink);
    }
    _handleAuthStateChanged(widget.authCubit.state);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _deepLinkSubscription?.cancel();
    widget.featureFlagsCubit.close();
    widget.pendingMobilePaymentCubit.close();
    _refreshNotifier.dispose();
    super.dispose();
  }

  GoRouter _createRouter(
    AppFeatureFlags featureFlags, {
    String? initialLocation,
  }) {
    return AppRouter.create(
      authCubit: widget.authCubit,
      onboardingCubit: widget.onboardingCubit,
      featureFlags: featureFlags,
      refreshListenable: _refreshNotifier,
      initialLocation: initialLocation,
    );
  }

  /// The tab shell's branches are fixed when the router is built, so a
  /// change in which tabs are visible needs a new router. Keep the user on
  /// the location they were viewing.
  void _rebuildRouterForFeatureFlags(AppFeatureFlags featureFlags) {
    final previousRouter = _router;
    final currentLocation =
        previousRouter.routerDelegate.currentConfiguration.uri.toString();
    setState(() {
      _router = _createRouter(
        featureFlags,
        initialLocation: currentLocation.isEmpty ? null : currentLocation,
      );
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previousRouter.dispose();
    });
  }

  static bool _visibleTabsChanged(
    FeatureFlagsState previous,
    FeatureFlagsState current,
  ) {
    return previous.featureFlags.showStatistics !=
            current.featureFlags.showStatistics ||
        previous.featureFlags.showFineBox != current.featureFlags.showFineBox;
  }

  Future<void> _handleAuthStateChanged(AuthState state) async {
    final user = state.user;
    unawaited(widget.featureFlagsCubit.updateScope(
      state.isAuthenticated ? (user?.id, user?.teamDetails?.id) : null,
    ));

    if (!state.isAuthenticated) {
      if (state.status == AuthStatus.unauthenticated) {
        unawaited(widget.pendingMobilePaymentCubit.cancel());
      }
      return;
    }

    await PushNotificationsService.instance.syncForUser(state.user);
  }

  void _handleDeepLink(String link) {
    final location = AppRouter.initialLocationFromPlatformRoute(link);
    if (location == null) return;

    _router.go(location);
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final targetLocation = notificationDestination(
      data,
      currentTeamId: widget.authCubit.state.user?.teamDetails?.id,
    );
    if (targetLocation == null) return;
    _pushNotificationRoute(targetLocation);
  }

  void _pushNotificationRoute(String location) {
    // Initial notification taps can be delivered during initState, before
    // GoRouter has parsed the initial shell route used as the push base.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_router.push<void>(location));
    });
  }

  bool get _supportsNativeDeepLinks {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        RepositoryProvider.value(value: widget.authRepository),
        RepositoryProvider.value(value: widget.onboardingRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: widget.authCubit),
          BlocProvider.value(value: widget.featureFlagsCubit),
          BlocProvider.value(value: widget.onboardingCubit),
          BlocProvider.value(value: widget.pendingMobilePaymentCubit),
        ],
        child: BlocConsumer<FeatureFlagsCubit, FeatureFlagsState>(
          listenWhen: _visibleTabsChanged,
          listener: (context, state) =>
              _rebuildRouterForFeatureFlags(state.featureFlags),
          builder: (context, featureFlagsState) => Provider.value(
            value: featureFlagsState.featureFlags,
            child: _buildApp(),
          ),
        ),
      ),
    );
  }

  Widget _buildApp() {
    return MaterialApp.router(
      title: 'Kopa',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('da'),
        Locale('en'),
      ],
      builder: (context, child) => MaintenanceGate(
        child: UpdateRequiredGate(
          child: MobilePayReturnPrompt(
            navigatorContext: () =>
                _router.routerDelegate.navigatorKey.currentContext,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
      routerConfig: _router,
    );
  }
}

class _AnimatedSplashApp extends StatelessWidget {
  const _AnimatedSplashApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _AnimatedSplashScreen(),
    );
  }
}

class _AnimatedSplashScreen extends StatelessWidget {
  const _AnimatedSplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final shortestSide = constraints.biggest.shortestSide;
          final width = shortestSide < 360 ? shortestSide * 0.62 : 230.0;
          final height =
              width * _splashAnimationCacheHeight / _splashAnimationCacheWidth;

          // The animation stays dead centre, where the native launch image
          // leaves off. The name sits under it without pushing it up.
          return Stack(
            children: [
              Center(
                child: Image.asset(
                  'assets/Walk_Kick_Animation_green.gif',
                  width: width,
                  fit: BoxFit.contain,
                  cacheWidth: _splashAnimationCacheWidth,
                  cacheHeight: _splashAnimationCacheHeight,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: constraints.maxHeight / 2 + height / 2 + 20,
                child: Center(
                  child: SvgPicture.asset(
                    'assets/logos/Logo.svg',
                    key: const ValueKey('splash-wordmark'),
                    width: 92,
                    semanticsLabel: 'Kopa',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashErrorApp extends StatelessWidget {
  const _SplashErrorApp({required this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: Scaffold(
        backgroundColor: AppColors.of(context).background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              kReleaseMode
                  ? currentL10n.uiKopaCouldNotStart
                  : currentL10n.uiStartupFailedWithError(error ?? ''),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.of(context).primary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
