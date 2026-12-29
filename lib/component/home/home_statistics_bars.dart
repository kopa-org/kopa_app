import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';

/// In form points for the latest matches, one bar each. A match without
/// points is a grey stub, minus points hang below the line in red.
class HomeFormBars extends StatelessWidget {
  static const _below = 10.0;

  final List<double?> points;

  const HomeFormBars({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final best = points.fold<double>(1, (max, p) => math.max(max, p ?? 0));

    Widget bar(double height, Color color) => Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(math.min(6, height / 2)),
          ),
        );

    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final room = constraints.maxHeight - _below;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [
              for (final value in points)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (value == null || value == 0)
                        bar(5, colors.switchOff)
                      else if (value > 0)
                        bar(math.max(5, value / best * room), colors.sunset),
                      SizedBox(
                        height: _below,
                        child: value != null && value < 0
                            ? Align(
                                alignment: Alignment.bottomCenter,
                                child: bar(8, colors.errorForeground),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The latest matches as dots: green when the player was in it, an empty
/// dashed ring when not.
class HomePlayedDots extends StatelessWidget {
  final List<bool> played;

  const HomePlayedDots({super.key, required this.played});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          spacing: 6,
          children: [
            for (final wasIn in played)
              CustomPaint(
                size: const Size.square(24),
                painter: _DotPainter(
                  color: wasIn ? colors.grass : colors.grey5,
                  filled: wasIn,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DotPainter extends CustomPainter {
  final Color color;
  final bool filled;

  const _DotPainter({required this.color, required this.filled});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (filled) {
      canvas.drawCircle(size.center(Offset.zero), size.width / 2, paint);
      return;
    }
    const dashes = 9;
    const sweep = 2 * math.pi / dashes;
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final rect = (Offset.zero & size).deflate(1);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * .6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DotPainter old) =>
      old.color != color || old.filled != filled;
}
