import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:kopa/config/app_feature_flags.dart';
import 'package:kopa/cubits/auth_cubit.dart';
import 'package:kopa/cubits/feature_flags_cubit.dart';
import 'package:kopa/cubits/onboarding_cubit.dart';
import 'package:kopa/cubits/pending_mobile_payment_cubit.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/user_details.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/navigation/router_refresh_notifier.dart';
import 'package:kopa/page/maintenance/maintenance_gate.dart';
import 'package:kopa/page/update_required/update_required_gate.dart';
import 'package:kopa/repositories/auth_repository.dart';
import 'package:kopa/repository/feature_flags_repository.dart';
import 'package:kopa/repository/onboarding_repository.dart';
import 'package:kopa/services/api_client.dart';
import 'package:kopa/theme/app_theme.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import 'device_profiles.dart';
import 'fake_backend.dart';

/// The one backend for this test isolate. Repositories hold on to
/// [ApiClient.shared] for the life of the isolate, so the shared client is
/// pinned to this backend once, and each test resets its routes.
final backend = FakeBackend();

/// Call from `main()` of every screen contract test file.
void setUpScreenContracts() {
  setUpAll(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=$fakeApiBaseUrl');
    // ApiClient.shared is created on first use and keeps the http.Client it
    // was created with. Creating it here, inside runWithClient, makes every
    // repository talk to the fake backend.
    http.runWithClient(() => ApiClient.shared, () => backend.client);
  });
  setUp(() {
    backend.reset();
    FlutterSecureStorage.setMockInitialValues({
      'token': 'screen-contract-token',
      'hasAuthenticatedBefore': 'true',
    });
  });
}

/// All main tabs on, as in production.
const allTabsOn = AppFeatureFlags(showStatistics: true, showFineBox: true);

/// Pumps the real app shell (router, tab bar, gates and theme) signed in as
/// [user], at [location], on [device].
///
/// This mirrors `KopaApp` in `lib/main.dart` but leaves out what needs a
/// device (push notifications, deep links, feature flag polling). Keep the
/// two in step when the app's providers or wrappers change.
Future<KopaTestApp> pumpKopaApp(
  WidgetTester tester, {
  required UserDetails user,
  required DeviceProfile device,
  String location = AppRouter.home,
  AppFeatureFlags featureFlags = allTabsOn,
}) async {
  device.applyTo(tester);

  final authRepository = _SignedInAuthRepository(user);
  final onboardingRepository = OnboardingRepository();
  final authCubit = AuthCubit(
    authRepository: authRepository,
    unregisterPushToken: () async {},
  )..updateUser(user);
  final onboardingCubit = OnboardingCubit(onboardingRepository);
  final featureFlagsCubit = FeatureFlagsCubit(
    repository: FeatureFlagsRepository(
      httpClient: backend.client,
      currentBuildNumberProvider: () async => 1000,
      authTokenProvider: () async => 'screen-contract-token',
    ),
    initialFeatureFlags: featureFlags,
  );
  final pendingPayments = PendingMobilePaymentCubit(
    load: () async => null,
    save: (_) async {},
    clear: () async {},
  );
  final refresh = RouterRefreshNotifier(authCubit.stream);
  final router = AppRouter.create(
    authCubit: authCubit,
    onboardingCubit: onboardingCubit,
    featureFlags: featureFlags,
    refreshListenable: refresh,
    initialLocation: location,
  );

  addTearDown(() async {
    router.dispose();
    refresh.dispose();
    await authCubit.close();
    await onboardingCubit.close();
    await featureFlagsCubit.close();
    await pendingPayments.close();
  });

  Widget app = MultiProvider(
    providers: [
      RepositoryProvider<AuthRepository>.value(value: authRepository),
      RepositoryProvider.value(value: onboardingRepository),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider.value(value: authCubit),
        BlocProvider.value(value: featureFlagsCubit),
        BlocProvider.value(value: onboardingCubit),
        BlocProvider.value(value: pendingPayments),
      ],
      child: Provider.value(
        value: featureFlags,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('da'), Locale('en')],
          locale: const Locale('da'),
          builder: (context, child) => MaintenanceGate(
            child: UpdateRequiredGate(child: child ?? const SizedBox.shrink()),
          ),
          routerConfig: router,
        ),
      ),
    ),
  );
  if (device.platform == TargetPlatform.iOS) {
    app = LiquidGlassWidgets.wrap(child: app);
  }

  await http.runWithClient(
    () async {
      await tester.pumpWidget(app);
      await settle(tester);
    },
    () => backend.client,
  );
  return KopaTestApp(router: router, authCubit: authCubit);
}

class KopaTestApp {
  KopaTestApp({required this.router, required this.authCubit});

  final GoRouter router;
  final AuthCubit authCubit;
}

/// Lets requests answer and animations finish without waiting for the tree
/// to go fully idle, which never happens on screens with looping animations.
Future<void> settle(
  WidgetTester tester, {
  Duration duration = const Duration(seconds: 3),
}) async {
  const step = Duration(milliseconds: 100);
  for (var elapsed = Duration.zero; elapsed < duration; elapsed += step) {
    await tester.pump(step);
  }
}

class _SignedInAuthRepository implements AuthRepository {
  _SignedInAuthRepository(this.user);

  final UserDetails user;

  @override
  Future<UserDetails?> getCurrentUser() async => user;
  @override
  Future<bool> login(String email, String password) async => true;
  @override
  Future<void> logout() async {}
  @override
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required int roleId,
  }) async =>
      false;
}

@visibleForTesting
String describeRequests() => backend.requests.join('\n');
