import 'package:flutter/material.dart';

/// Fades and slides [child] in from [offset] when it first appears. Without
/// animations it is simply there.
class Entrance extends StatefulWidget {
  final Offset offset;
  final Duration duration;
  final Duration delay;
  final Widget child;

  const Entrance({
    super.key,
    this.offset = const Offset(0, 18),
    this.duration = const Duration(milliseconds: 450),
    this.delay = Duration.zero,
    required this.child,
  });

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.delay + widget.duration,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: const Cubic(.22, 1, .36, 1),
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Opacity(
          opacity: _progress.value.clamp(0, 1),
          child: Transform.translate(
            offset: widget.offset * (1 - _progress.value),
            child: child,
          ),
        ),
        child: widget.child,
      );
}
