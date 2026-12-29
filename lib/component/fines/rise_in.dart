import 'package:flutter/material.dart';

/// Lets [child] rise a little into place when it first appears. Still when
/// the phone asks for less motion.
class RiseIn extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const RiseIn({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  static const _length = Duration(milliseconds: 350);

  late final _controller =
      AnimationController(vsync: this, duration: widget.delay + _length);
  late final _rise = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMilliseconds / (widget.delay + _length).inMilliseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _rise,
        builder: (context, child) => Opacity(
          opacity: _rise.value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - _rise.value)),
            child: child,
          ),
        ),
        child: widget.child,
      );
}
