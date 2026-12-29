import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:kopa/component/button/nav_bar_add_button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';

/// On iOS a tab page's create actions live in a "+" button at the trailing
/// end of the tab bar, where the thumb already is. This file connects the
/// two: the page declares its actions with [TabBarAddActions], and the tab
/// bar reads them through [TabBarAddScope].
///
/// Pages shown without the tab bar (pushed over it) have no scope above
/// them and keep the "+" in their header. Android keeps its FAB.

/// What the tab bar's "+" does for the page on screen.
@immutable
class TabBarAddEntry {
  /// Read by VoiceOver and shown as the action sheet's title.
  final String label;
  final List<AddAction> actions;

  /// Put on the "+" itself, so tests find it the same way as the FAB.
  final Key? buttonKey;
  final KopaIcons icon;

  const TabBarAddEntry({
    required this.label,
    required this.actions,
    this.buttonKey,
    this.icon = KopaIcons.plus,
  });

  bool get isEnabled => actions.any((action) => action.onPressed != null);
}

/// Holds the create actions of whichever page is on screen.
class TabBarAddController extends ChangeNotifier {
  // Insertion ordered: the page that registered last is the one on screen.
  final _entries = <Object, TabBarAddEntry>{};
  bool _notifyScheduled = false;
  bool _disposed = false;

  TabBarAddEntry? get current => _entries.isEmpty ? null : _entries.values.last;

  void _set(Object owner, TabBarAddEntry? entry) {
    final before = current;
    _entries.remove(owner);
    if (entry != null) _entries[owner] = entry;
    final after = current;

    // The bar only shows the label and whether the button is there; the
    // actions themselves are read when it is tapped.
    final looksTheSame = before?.label == after?.label &&
        before?.buttonKey == after?.buttonKey &&
        before?.icon == after?.icon &&
        before?.isEnabled == after?.isEnabled &&
        (before == null) == (after == null);
    if (!looksTheSame) _notify();
  }

  void _notify() {
    // Pages register while they build; the bar can't rebuild in the same
    // frame, so tell it right after.
    final building = SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks;
    if (!building) {
      notifyListeners();
      return;
    }
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _notifyScheduled = false;
      if (!_disposed) notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Put around the tab bar and the tab pages. Owns the controller.
class TabBarAddHost extends StatefulWidget {
  final Widget child;

  const TabBarAddHost({super.key, required this.child});

  @override
  State<TabBarAddHost> createState() => _TabBarAddHostState();
}

class _TabBarAddHostState extends State<TabBarAddHost> {
  final _controller = TabBarAddController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TabBarAddScope(controller: _controller, child: widget.child);
}

class TabBarAddScope extends InheritedNotifier<TabBarAddController> {
  const TabBarAddScope({
    super.key,
    required TabBarAddController controller,
    required super.child,
  }) : super(notifier: controller);

  /// The controller, without listening to it. Null outside the tab shell.
  static TabBarAddController? controllerOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TabBarAddScope>()?.notifier;

  /// The current page's create actions; rebuilds [context] when they change.
  static TabBarAddEntry? entryOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<TabBarAddScope>()
      ?.notifier
      ?.current;
}

/// Whether this page's create actions go in the tab bar's "+" button
/// rather than in its header: iOS only, and only under the tab bar.
bool usesTabBarAddButton(BuildContext context) =>
    usesNavBarAddButton(context) &&
    TabBarAddScope.controllerOf(context) != null;

/// Declares the create actions of the page around [child].
///
/// They show in the tab bar while the page is on screen: not while another
/// tab is selected, and not while another page covers this one. Pass no
/// actions when the page currently has nothing to create.
class TabBarAddActions extends StatefulWidget {
  final String label;
  final List<AddAction> actions;

  /// Key for the "+" in the tab bar.
  final Key? buttonKey;

  /// Replaces the "+" when the page's one action has a clearer icon.
  final KopaIcons icon;
  final Widget child;

  const TabBarAddActions({
    super.key,
    required this.label,
    required this.actions,
    required this.child,
    this.buttonKey,
    this.icon = KopaIcons.plus,
  });

  @override
  State<TabBarAddActions> createState() => _TabBarAddActionsState();
}

class _TabBarAddActionsState extends State<TabBarAddActions> {
  TabBarAddController? _controller;

  void _sync() {
    final controller = usesTabBarAddButton(context)
        ? TabBarAddScope.controllerOf(context)
        : null;
    if (controller != _controller) {
      _controller?._set(this, null);
      _controller = controller;
    }
    // Hidden tabs and covered pages have their tickers muted; that is the
    // signal that this page is not the one on screen.
    final onScreen = TickerMode.of(context);
    controller?._set(
      this,
      onScreen && widget.actions.isNotEmpty
          ? TabBarAddEntry(
              label: widget.label,
              actions: widget.actions,
              buttonKey: widget.buttonKey,
              icon: widget.icon,
            )
          : null,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(TabBarAddActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _controller?._set(this, null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
