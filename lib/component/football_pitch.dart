import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';

class FootballPitch extends StatelessWidget {
  final Widget? child;
  final EdgeInsetsGeometry linePadding;
  final BorderRadius borderRadius;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;

  const FootballPitch({
    super.key,
    this.child,
    this.linePadding = const EdgeInsets.all(12),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.borderWidth = 1.5,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.pitch,
            borderRadius: borderRadius,
            border: Border.all(
                color: AppColors.of(context).white, width: borderWidth),
            boxShadow: boxShadow,
          ),
          child: Stack(
            children: [
              for (var i = 0; i < 7; i++)
                Positioned(
                  top: i * height / 7,
                  left: 0,
                  right: 0,
                  height: height / 14,
                  child: ColoredBox(
                    color: colors.pitchStripe.withValues(alpha: 0.3),
                  ),
                ),
              Positioned.fill(
                child: Padding(
                  padding: linePadding,
                  child: CustomPaint(
                    painter: FootballPitchPainter(lineColor: colors.white),
                  ),
                ),
              ),
              if (child != null) Positioned.fill(child: child!),
            ],
          ),
        );
      },
    );
  }
}

class FootballPitchPainter extends CustomPainter {
  final Color lineColor;

  FootballPitchPainter({Color? lineColor})
      : lineColor = lineColor ?? AppColors.light.white;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final thinPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawRect(Offset.zero & size, paint);
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      paint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.12,
      paint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      3,
      Paint()..color = lineColor.withValues(alpha: 0.5),
    );
    _drawBoxFromGoalLine(
      canvas,
      size,
      paint,
      width: size.width * 0.44,
      height: size.height * 0.18,
      isTop: true,
    );
    _drawBoxFromGoalLine(
      canvas,
      size,
      thinPaint,
      width: size.width * 0.22,
      height: size.height * 0.07,
      isTop: true,
    );
    _drawBoxFromGoalLine(
      canvas,
      size,
      paint,
      width: size.width * 0.44,
      height: size.height * 0.18,
      isTop: false,
    );
    _drawBoxFromGoalLine(
      canvas,
      size,
      thinPaint,
      width: size.width * 0.22,
      height: size.height * 0.07,
      isTop: false,
    );
  }

  void _drawBoxFromGoalLine(
    Canvas canvas,
    Size size,
    Paint paint, {
    required double width,
    required double height,
    required bool isTop,
  }) {
    final left = (size.width - width) / 2;
    final top = isTop ? 0.0 : size.height - height;

    canvas.drawRect(
      Rect.fromLTWH(left, top, width, height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant FootballPitchPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

/// The pitch on match pages: white with thin green lines, so the players'
/// colours stand out.
class WhitePitch extends StatelessWidget {
  final Widget? child;
  final double borderRadius;
  final double lineWidth;

  const WhitePitch({
    super.key,
    this.child,
    this.borderRadius = 20,
    this.lineWidth = 2,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: ColoredBox(
        color: colors.surface,
        child: CustomPaint(
          painter: WhitePitchPainter(
            lineColor: colors.grass.withValues(alpha: .28),
            lineWidth: lineWidth,
          ),
          child: SizedBox.expand(child: child),
        ),
      ),
    );
  }
}

class WhitePitchPainter extends CustomPainter {
  final Color lineColor;
  final double lineWidth;

  const WhitePitchPainter({required this.lineColor, required this.lineWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth;
    final boxHeight = size.height * .13;
    final box = Rect.fromLTWH(size.width / 4, 0, size.width / 2, boxHeight);

    // One path, so crossing lines do not get darker.
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height / 2)
        ..lineTo(size.width, size.height / 2)
        ..moveTo(box.left, 0)
        ..lineTo(box.left, boxHeight)
        ..lineTo(box.right, boxHeight)
        ..lineTo(box.right, 0)
        ..moveTo(box.left, size.height)
        ..lineTo(box.left, size.height - boxHeight)
        ..lineTo(box.right, size.height - boxHeight)
        ..lineTo(box.right, size.height)
        ..addOval(Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: size.width * .15,
        )),
      paint,
    );
  }

  @override
  bool shouldRepaint(WhitePitchPainter old) =>
      old.lineColor != lineColor || old.lineWidth != lineWidth;
}
