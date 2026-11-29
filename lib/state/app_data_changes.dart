import 'dart:async';

/// The kinds of team data a successful write can change.
///
/// Repositories publish these after the API confirms a write, so every cubit
/// that shows that data can refetch, wherever in the app the change was made.
enum AppDataChange {
  /// Events were created, edited or deleted, or attendance, squads or lineups
  /// changed.
  events,

  /// A result or a match event (goal, assist, card) changed.
  results,

  /// A player of the match poll, vote or Player+ rating changed.
  polls,

  /// Fines, fine types or the fine box balance changed.
  fines,

  /// A season was started, or a calendar import replaced the schedule.
  seasons,
}

class AppDataChanges {
  AppDataChanges._();

  static final StreamController<AppDataChange> _controller =
      StreamController<AppDataChange>.broadcast();

  static Stream<AppDataChange> get stream => _controller.stream;

  static void notify(AppDataChange change) => _controller.add(change);
}

/// Calls [onChange] after one of [kinds] is published.
///
/// One save often publishes several changes (a result and its goals), so a
/// burst within [debounce] triggers a single refetch.
class AppDataChangeSubscription {
  final Set<AppDataChange> kinds;
  final void Function() onChange;
  final Duration debounce;
  late final StreamSubscription<AppDataChange> _subscription;
  Timer? _timer;

  AppDataChangeSubscription({
    required this.kinds,
    required this.onChange,
    Stream<AppDataChange>? changes,
    this.debounce = const Duration(milliseconds: 250),
  }) {
    _subscription = (changes ?? AppDataChanges.stream).listen(_onData);
  }

  void _onData(AppDataChange change) {
    if (!kinds.contains(change)) return;
    _timer?.cancel();
    _timer = Timer(debounce, onChange);
  }

  Future<void> cancel() {
    _timer?.cancel();
    return _subscription.cancel();
  }
}
