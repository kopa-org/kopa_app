import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kopa/utils/analytics_events.dart';

/// `AppAnalytics.logEvent` throws in debug builds on an event that is not
/// listed, which breaks the button that logs it. This finds them all at once.
void main() {
  test('every event the app logs is listed in AnalyticsEvents', () {
    final unlisted = <String>[];
    var found = 0;
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync();
      for (final call in RegExp(r'\blogEvent\(').allMatches(source)) {
        for (final name in RegExp("'([a-z0-9_]+)'")
            .allMatches(_firstArgument(source, call.end))) {
          found++;
          if (!AnalyticsEvents.all.contains(name[1])) {
            unlisted.add('${file.path}: ${name[1]}');
          }
        }
      }
    }
    expect(found, greaterThan(50), reason: 'the search itself must work');
    expect(unlisted, isEmpty);
  });
}

/// The source of the call's first argument, which may be a condition that
/// picks between two names.
String _firstArgument(String source, int start) {
  var depth = 0;
  for (var i = start; i < source.length; i++) {
    final char = source[i];
    if (depth == 0 && (char == ',' || char == ')')) {
      return source.substring(start, i);
    }
    if ('([{'.contains(char)) depth++;
    if (')]}'.contains(char)) depth--;
  }
  return source.substring(start);
}
