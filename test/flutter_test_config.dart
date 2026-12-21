import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kopa/l10n/current_l10n.dart';

/// Runs tests in Danish, the app's primary language, unless a test sets
/// its own locale.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final platformDispatcher =
      TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;

  await _preloadAppFonts();

  setUp(() {
    debugCurrentL10nLocale = const Locale('da');
    platformDispatcher.localeTestValue = const Locale('da');
    platformDispatcher.localesTestValue = const [Locale('da')];
  });
  await testMain();
}

/// Loads the bundled Rethink Sans weights before any test runs.
///
/// GoogleFonts loads a weight the first time a text style asks for it. When
/// the load finishes the engine broadcasts a fonts change, which schedules a
/// relayout frame. If that lands after the first test in a file has torn its
/// widget tree down, the test fails with "An animation is still running even
/// after the widget tree was disposed". Loading every weight up front, while
/// nothing is on screen, means no test ever triggers a font load.
Future<void> _preloadAppFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  for (final weight in FontWeight.values) {
    GoogleFonts.rethinkSans(fontWeight: weight);
  }
  await GoogleFonts.pendingFonts();
}
