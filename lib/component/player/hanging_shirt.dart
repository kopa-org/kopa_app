import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/theme/app_colors.dart';

/// A shirt on a hanger that swings when it appears. Put it right under a
/// rail; the hook reaches 18 px above the shirt.
///
/// With [drops] it first falls into place from above: "Kampens spiller".
class HangingShirt extends StatefulWidget {
  final String name;
  final String? position;
  final double width;
  final bool showName;
  final bool drops;
  final Duration delay;

  const HangingShirt({
    super.key,
    required this.name,
    this.position,
    this.width = 104,
    this.showName = false,
    this.drops = false,
    this.delay = Duration.zero,
  });

  static const hookHeight = 18.0;

  @override
  State<HangingShirt> createState() => _HangingShirtState();
}

class _HangingShirtState extends State<HangingShirt>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500) + widget.delay,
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
    _controller.dispose();
    super.dispose();
  }

  /// A swing that dies out, from 7 degrees to still.
  double _angle(double t) =>
      7 * math.pi / 180 * math.cos(t * math.pi * 3.5) * math.pow(1 - t, 1.6);

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).dirt;
    final total = _controller.duration!.inMilliseconds;
    final wait = widget.delay.inMilliseconds / total;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = ((_controller.value - wait) / (1 - wait)).clamp(0.0, 1.0);
        final fall = widget.drops
            ? -230 * (1 - Curves.easeInCubic.transform((t / .35).clamp(0, 1)))
            : 0.0;
        final swing = widget.drops ? ((t - .35) / .65).clamp(0.0, 1.0) : t;
        return Transform.translate(
          offset: Offset(0, fall),
          child: Transform.rotate(
            angle: _angle(swing),
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: HangingShirt.hookHeight),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            PlayerShirt(
              name: widget.name,
              position: widget.position,
              width: widget.width,
              showName: widget.showName,
            ),
            Positioned(
              top: -HangingShirt.hookHeight - 2,
              child: CustomPaint(
                size: const Size(24, 26),
                painter: ShirtHookPainter(color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The hanger a shirt hangs from, drawn on 24 x 26.
class ShirtHookPainter extends CustomPainter {
  final Color color;

  const ShirtHookPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(12, 25)
        ..lineTo(12, 16)
        ..cubicTo(12, 14, 17, 13, 17, 8.5)
        ..arcToPoint(
          const Offset(7.5, 7),
          radius: const Radius.circular(5),
          clockwise: false,
        ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(ShirtHookPainter old) => old.color != color;
}

/// The rail shirts hang from.
class ShirtRail extends StatelessWidget {
  const ShirtRail({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: AppColors.of(context).dirt,
        child: const SizedBox(height: 6, width: double.infinity),
      );
}
