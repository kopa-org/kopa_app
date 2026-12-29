import 'package:flutter/material.dart';

/// The curve everything in Kopa settles with.
const settleCurve = Cubic(.22, 1, .36, 1);

/// Fades its child in while it rises into place, once, when it first shows.
/// Give the items of a list a growing [delay].
class Rise extends StatefulWidget {
  final Duration delay;
  final Widget child;

  const Rise({super.key, this.delay = Duration.zero, required this.child});

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  static const _length = Duration(milliseconds: 500);

  late final _controller = AnimationController(
    vsync: this,
    duration: _length + widget.delay,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMilliseconds / _controller.duration!.inMilliseconds,
      1,
      curve: settleCurve,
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
  Widget build(BuildContext context) => FadeTransition(
        opacity: _progress,
        child: AnimatedBuilder(
          animation: _progress,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 18 * (1 - _progress.value)),
            child: child,
          ),
          child: widget.child,
        ),
      );
}
