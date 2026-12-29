import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Loads the bundled Rethink Sans before any test runs; tests draw with a
/// placeholder font otherwise, and measure the wrong sizes.
Future<void> _preloadAppFonts() async {
  final loader = FontLoader('Rethink Sans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/RethinkSans-$weight.ttf'));
  }
  await loader.load();
}
