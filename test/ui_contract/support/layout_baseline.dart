import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// How far a control may move or resize before it counts as moved, in
/// logical pixels.
const layoutTolerance = 2.0;

/// Where baselines live, relative to the package root (`flutter test` runs
/// from there).
const baselineDir = 'test/ui_contract/baselines';

/// One thing the user can tap, as the accessibility tree reports it.
class Tappable {
  Tappable(this.label, this.rect);

  factory Tappable.fromJson(Map<String, dynamic> json) {
    final r = (json['rect'] as List).cast<num>();
    return Tappable(
      (json['label'] as String).replaceAll(_numbers, '#'),
      Rect.fromLTWH(
          r[0].toDouble(), r[1].toDouble(), r[2].toDouble(), r[3].toDouble()),
    );
  }

  final String label;
  final Rect rect;

  Map<String, dynamic> toJson() => {
        'label': label,
        'rect': [
          _round(rect.left),
          _round(rect.top),
          _round(rect.width),
          _round(rect.height),
        ],
      };

  static double _round(double value) => (value * 2).roundToDouble() / 2;
}

/// Every tappable control on screen right now, in reading order.
///
/// Labels are normalized so a baseline doesn't change from day to day:
/// numbers become `#` and month and weekday names become `<month>` and
/// `<day>`, because fixtures put events relative to today.
List<Tappable> visibleTappables(WidgetTester tester) {
  final view = tester.view;
  final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
  final tappables = <Tappable>[];
  for (final node in tester.semantics.simulatedAccessibilityTraversal()) {
    final data = node.getSemanticsData();
    if (!data.hasAction(SemanticsAction.tap)) continue;
    if (data.flagsCollection.isHidden) continue;
    final rect = _globalRect(node, view.devicePixelRatio);
    if (!rect.overlaps(screen) || rect.isEmpty) continue;
    final label = [data.label, data.value, data.tooltip]
        .where((part) => part.trim().isNotEmpty)
        .join(' | ');
    tappables.add(Tappable(normalizeLabel(label), rect));
  }
  return tappables;
}

Rect _globalRect(SemanticsNode node, double pixelRatio) {
  var rect = node.rect;
  SemanticsNode? current = node;
  while (current != null) {
    final transform = current.transform;
    if (transform != null) rect = MatrixUtils.transformRect(transform, rect);
    current = current.parent;
  }
  return Rect.fromLTRB(
    rect.left / pixelRatio,
    rect.top / pixelRatio,
    rect.right / pixelRatio,
    rect.bottom / pixelRatio,
  );
}

final _months = RegExp(
  r'\b(januar|februar|marts|april|maj|juni|juli|august|september|oktober|'
  r'november|december|january|february|march|may|june|july|october|'
  r'jan|feb|mar|apr|jun|jul|aug|sep|sept|okt|oct|nov|dec)\b\.?',
  caseSensitive: false,
);
final _weekdays = RegExp(
  r'\b(mandag|tirsdag|onsdag|torsdag|fredag|lørdag|søndag|i dag|i morgen|'
  r'i går|monday|tuesday|wednesday|thursday|friday|saturday|sunday|today|'
  r'tomorrow|yesterday|man|tirs|tir|ons|tors|tor|fre|lør|søn|'
  r'mon|tue|wed|thu|fri|sat|sun)\b\.?',
  caseSensitive: false,
);

/// A whole number, or a run of `#` in a baseline written one `#` per digit.
/// The 2nd and the 26th must read the same, or the checks fail every time the
/// fixtures cross into a new month.
final _numbers = RegExp(r'[\d#]+');

String normalizeLabel(String label) => label
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll(_numbers, '#')
    .replaceAll(_months, '<month>')
    .replaceAll(_weekdays, '<day>')
    .trim();

/// Compares [current] (from [visibleTappables]) with the stored baseline for
/// [screen], [role] and [device], and returns what changed, or null if
/// nothing did. With `--update-goldens` it writes the baseline instead.
String? checkLayoutBaseline(
  List<Tappable> current, {
  required String screen,
  required String role,
  required String device,
}) {
  final file = File('$baselineDir/$screen.$role.$device.json');
  final where = '$screen (role: $role, device: $device)';

  if (autoUpdateGoldenFiles) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({
            'screen': screen,
            'role': role,
            'device': device,
            'tappables': current.map((tappable) => tappable.toJson()).toList(),
          })}\n',
    );
    return null;
  }

  if (!file.existsSync()) {
    return '$where has no layout baseline yet ($file).\n'
        'Create it with: flutter test --update-goldens test/ui_contract';
  }
  final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  final baseline = (json['tappables'] as List)
      .map((entry) => Tappable.fromJson(entry as Map<String, dynamic>))
      .toList();

  final problems = diffTappables(baseline, current);
  if (problems.isEmpty) return null;
  return 'Layout of $where changed:\n'
      '${problems.map((line) => '  $line').join('\n')}\n\n'
      'If this is intended, update the baselines and review the JSON diff:\n'
      '  flutter test --update-goldens test/ui_contract';
}

/// Lines describing what was removed, added or moved between [baseline]
/// and [current]. Controls are matched by label, and by order among
/// controls with the same label.
List<String> diffTappables(List<Tappable> baseline, List<Tappable> current) {
  Map<String, List<Tappable>> byLabel(List<Tappable> tappables) {
    final map = <String, List<Tappable>>{};
    for (final tappable in tappables) {
      map.putIfAbsent(tappable.label, () => []).add(tappable);
    }
    return map;
  }

  final before = byLabel(baseline);
  final after = byLabel(current);
  final problems = <String>[];
  final labels = {...before.keys, ...after.keys};
  for (final label in labels) {
    final was = before[label] ?? const [];
    final now = after[label] ?? const [];
    final shown = label.isEmpty ? '<no label>' : '"$label"';
    for (var i = 0; i < was.length || i < now.length; i++) {
      if (i >= now.length) {
        problems.add('missing  $shown, was at ${_fmt(was[i].rect)}');
      } else if (i >= was.length) {
        problems.add('new      $shown at ${_fmt(now[i].rect)}');
      } else if (_moved(was[i].rect, now[i].rect)) {
        problems.add('moved    $shown  ${_fmt(was[i].rect)}  →  '
            '${_fmt(now[i].rect)}');
      }
    }
  }
  return problems;
}

bool _moved(Rect a, Rect b) =>
    (a.left - b.left).abs() > layoutTolerance ||
    (a.top - b.top).abs() > layoutTolerance ||
    (a.width - b.width).abs() > layoutTolerance ||
    (a.height - b.height).abs() > layoutTolerance;

String _fmt(Rect rect) => '(${rect.left.toStringAsFixed(0)}, '
    '${rect.top.toStringAsFixed(0)}) '
    '${rect.width.toStringAsFixed(0)}×${rect.height.toStringAsFixed(0)}';
