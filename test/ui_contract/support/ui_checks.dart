import 'dart:ui' show Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fails unless the first widget [finder] matches can really be used: it is
/// on screen, inside the safe area, not see-through, not covered by anything
/// else, and enabled.
///
/// With [scrollIntoView] the control may start below the fold; it is
/// scrolled into view first, and must then pass the same checks.
Future<void> expectUsable(
  WidgetTester tester,
  Finder finder, {
  required String name,
  required String where,
  bool scrollIntoView = false,
  bool mustBeTappable = true,
}) async {
  if (finder.evaluate().isEmpty) {
    fail('$where: "$name" is not on the screen at all.\n'
        'Looked for: ${finder.describeMatch(Plurality.zero)}');
  }
  // A finder can match more than one widget: both children of a
  // cross-fade, or one per list row where only some rows show it. Check the
  // first one that is actually showing, if any is.
  var target = finder.first;
  final matches = finder.evaluate().length;
  for (var i = 0; i < matches; i++) {
    final candidate = finder.at(i);
    final object = tester.renderObject(candidate);
    final size = object is RenderBox && object.hasSize ? object.size : null;
    final showing = size != null && size.width >= 1 && size.height >= 1;
    if (showing && _hiddenBy(object) == null) {
      target = candidate;
      break;
    }
  }

  if (scrollIntoView) {
    await tester.ensureVisible(target);
    await tester.pump(const Duration(milliseconds: 300));
  }

  final rect = tester.getRect(target);
  final view = tester.view;
  final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
  final safeTop = view.padding.top / view.devicePixelRatio;

  if (rect.width < 1 || rect.height < 1) {
    fail('$where: "$name" has no size ($rect), so nobody can see or tap it.');
  }
  if (!_inside(screen, rect)) {
    fail('$where: "$name" is ${screen.overlaps(rect) ? 'partly' : 'fully'} '
        'off screen.\n  control: ${_fmt(rect)}\n  screen:  ${_fmt(screen)}');
  }
  if (rect.top < safeTop - 0.5) {
    fail('$where: "$name" reaches under the status bar / notch.\n'
        '  control top: ${rect.top.toStringAsFixed(1)}, '
        'safe area starts at ${safeTop.toStringAsFixed(1)}');
  }

  final hidden = _hiddenBy(tester.renderObject(target));
  if (hidden != null) {
    fail('$where: "$name" is in the tree but $hidden.');
  }

  if (target.hitTestable().evaluate().isEmpty) {
    fail('$where: "$name" is covered by something else, so a tap at its '
        'center lands on ${_topmostAt(tester, rect.center)} instead.\n'
        '  control: ${_fmt(rect)}');
  }

  if (mustBeTappable) {
    // A label inside a button shares the button's semantics node, which is
    // an ancestor; a wrapper around a button has it as a descendant.
    final tapNode = _tapNodeBelow(tester.renderObject(target)) ??
        tester.getSemantics(target);
    final data = tapNode.getSemanticsData();
    if (!data.hasAction(SemanticsAction.tap)) {
      fail('$where: "$name" is visible but does not respond to taps '
          '(it is disabled, or lost its tap handler).');
    }
    if (data.flagsCollection.isEnabled == Tristate.isFalse) {
      fail('$where: "$name" is visible but disabled.');
    }
  }
}

/// The first semantics node in [object]'s subtree that takes taps.
SemanticsNode? _tapNodeBelow(RenderObject object) {
  final node = object.debugSemantics;
  if (node != null && node.getSemanticsData().hasAction(SemanticsAction.tap)) {
    return node;
  }
  SemanticsNode? found;
  object.visitChildren((child) => found ??= _tapNodeBelow(child));
  return found;
}

/// Fails if [finder] matches anything on screen, for controls a role must
/// not be offered.
void expectAbsent(
  Finder finder, {
  required String name,
  required String where,
}) {
  final matches = finder.evaluate();
  if (matches.isNotEmpty) {
    fail('$where: "$name" is shown, but this role must not have it.');
  }
}

bool _inside(Rect outer, Rect inner) =>
    inner.left >= outer.left - 0.5 &&
    inner.top >= outer.top - 0.5 &&
    inner.right <= outer.right + 0.5 &&
    inner.bottom <= outer.bottom + 0.5;

/// Why a laid-out render object would still be invisible or inert, or null.
String? _hiddenBy(RenderObject object) {
  RenderObject? node = object;
  while (node != null) {
    if (node is RenderOpacity && node.opacity == 0) {
      return 'fully transparent (Opacity 0)';
    }
    if (node is RenderAnimatedOpacity && node.opacity.value == 0) {
      return 'fully transparent (faded out)';
    }
    if (node is RenderOffstage && node.offstage) return 'offstage';
    if (node is RenderIgnorePointer && node.ignoring) {
      return 'inside an IgnorePointer, so taps do nothing';
    }
    if (node is RenderAbsorbPointer && node.absorbing) {
      return 'inside an AbsorbPointer, so taps do nothing';
    }
    node = node.parent;
  }
  return null;
}

String _topmostAt(WidgetTester tester, Offset position) {
  final result = HitTestResult();
  tester.binding.hitTestInView(result, position, tester.view.viewId);
  for (final entry in result.path) {
    final target = entry.target;
    if (target is RenderObject) {
      final creator = target.debugCreator;
      if (creator is DebugCreator) {
        return creator.element.widget.toStringShort();
      }
      return target.runtimeType.toString();
    }
  }
  return 'nothing';
}

String _fmt(Rect rect) => '(${rect.left.toStringAsFixed(1)}, '
    '${rect.top.toStringAsFixed(1)}) '
    '${rect.width.toStringAsFixed(1)}×${rect.height.toStringAsFixed(1)}';
