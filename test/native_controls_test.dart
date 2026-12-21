import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// System-level controls must follow the platform: an iPhone gets iOS
/// alerts, spinners and banners, an Android phone gets Material ones. The
/// helpers in `lib/component/adaptive/` make that choice in one place, so
/// the rest of the app must go through them and not pick a platform's
/// widget directly. See docs/native-feel-checklist.md.
void main() {
  // What to use instead, per pattern.
  final rules = <String, (RegExp, String)>{
    'alert': (
      RegExp(r'\bshowCupertinoDialog\b|(?<![A-Za-z])showDialog\b'),
      'showAdaptiveDialog with AlertDialog.adaptive and AppDialogAction',
    ),
    'spinner': (
      RegExp(r'\b(?:CircularProgressIndicator|CupertinoActivityIndicator)\('),
      'AppSpinner',
    ),
    'snackbar': (
      RegExp(r'\bshowSnackBar\('),
      'AppMessenger.of(context).show',
    ),
    'pull-to-refresh': (
      RegExp(r'\bRefreshIndicator\('),
      'RefreshIndicator.adaptive',
    ),
    'switch': (
      RegExp(r'\b(?:CupertinoSwitch|Switch)\('),
      'Switch.adaptive',
    ),
  };

  // Files that pick the platform themselves, on purpose.
  const allowed = {
    // Builds a different scroll view per platform, each with its own
    // refresh control.
    'lib/component/match/match_details_pinned_scroll_view.dart': {
      'pull-to-refresh'
    },
  };

  test('system controls go through the adaptive helpers', () {
    final offences = <String>[];
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) =>
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/component/adaptive/'));

    for (final file in files) {
      final source = file.readAsStringSync();
      for (final MapEntry(key: name, value: (pattern, instead))
          in rules.entries) {
        if (allowed[file.path]?.contains(name) ?? false) continue;
        if (pattern.hasMatch(source)) {
          offences.add('${file.path}: platform-fixed $name; use $instead.');
        }
      }
    }

    expect(offences, isEmpty, reason: offences.join('\n'));
  });
}
