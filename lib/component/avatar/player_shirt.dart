import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A player's shirt, coloured by the line they play in, with their initials
/// on the back and optionally their first name above.
///
/// [PlayerShirt.empty] is only the dashed outline: a player who can be
/// picked but is not, or a place nobody has taken yet.
class PlayerShirt extends StatelessWidget {
  final String name;
  final String? position;
  final double width;
  final bool showName;
  final bool _empty;

  const PlayerShirt({
    super.key,
    required this.name,
    this.position,
    this.width = 88,
    this.showName = false,
  }) : _empty = false;

  const PlayerShirt.empty({super.key, this.name = '', this.width = 88})
      : position = null,
        showName = false,
        _empty = true;

  static const aspectRatio = 120 / 112;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (shirt, text) = _empty
        ? (colors.surface, colors.dirt)
        : colors.playerLine(PlayerLine.of(position));

    return SizedBox(
      width: width,
      height: width / aspectRatio,
      child: CustomPaint(
        painter: PlayerShirtPainter(
          shirt: shirt,
          text: text,
          outline: _empty ? colors.grey5 : null,
          shade: colors.black,
          initials: name.isEmpty ? '' : AppAvatar.initialsOf(name),
          firstName: showName ? name.trim().split(RegExp(r'\s+')).first : null,
          textStyle: styles.bodyBold,
        ),
      ),
    );
  }
}

class PlayerShirtPainter extends CustomPainter {
  final Color shirt;
  final Color text;

  /// A line around the shirt; null for none.
  final Color? outline;

  /// Whether [outline] is dashed, as on a shirt nobody wears yet. A solid one
  /// keeps a white shirt visible on a light page.
  final bool dashed;

  /// The front of the shirt: an open collar and nothing written on it.
  final bool front;
  final Color shade;
  final String initials;
  final String? firstName;
  final TextStyle textStyle;

  const PlayerShirtPainter({
    required this.shirt,
    required this.text,
    required this.shade,
    required this.initials,
    required this.textStyle,
    this.outline,
    this.dashed = true,
    this.front = false,
    this.firstName,
  });

  // Drawn on a 120 x 112 grid, as in the design.
  static final Path _body = Path()
    ..moveTo(42, 8)
    ..cubicTo(46, 12, 74, 12, 78, 8)
    ..lineTo(92, 13)
    ..cubicTo(97, 15, 100, 18, 102, 23)
    ..lineTo(113, 48)
    ..cubicTo(114, 50, 113, 52, 111, 53)
    ..lineTo(97, 59)
    ..cubicTo(95, 60, 93, 59, 92, 57)
    ..lineTo(89, 51)
    ..lineTo(89, 100)
    ..cubicTo(89, 103, 87, 105, 84, 105)
    ..cubicTo(68, 108, 52, 108, 36, 105)
    ..cubicTo(33, 105, 31, 103, 31, 100)
    ..lineTo(31, 51)
    ..lineTo(28, 57)
    ..cubicTo(27, 59, 25, 60, 23, 59)
    ..lineTo(9, 53)
    ..cubicTo(7, 52, 6, 50, 7, 48)
    ..lineTo(18, 23)
    ..cubicTo(20, 18, 23, 15, 28, 13)
    ..close();

  static final Path _folds = Path()
    ..moveTo(89, 51)
    ..lineTo(89, 100)
    ..cubicTo(89, 103, 87, 105, 84, 105)
    ..cubicTo(80, 105.8, 76, 106.3, 72, 106.7)
    ..cubicTo(81, 90, 83, 68, 80, 38)
    ..lineTo(88, 46)
    ..close()
    ..moveTo(31, 51)
    ..lineTo(31, 100)
    ..cubicTo(31, 103, 33, 105, 36, 105)
    ..lineTo(41, 105.8)
    ..cubicTo(36, 90, 35, 70, 36, 52)
    ..lineTo(33, 46)
    ..close();

  static final Path _sleeves = Path()
    ..moveTo(11.5, 40.5)
    ..lineTo(30, 48.5)
    ..moveTo(108.5, 40.5)
    ..lineTo(90, 48.5);

  static final Path _collar = Path()
    ..moveTo(42, 8)
    ..cubicTo(46, 13.5, 74, 13.5, 78, 8);

  static final Path _openCollar = Path()
    ..moveTo(42, 8)
    ..cubicTo(45, 21, 75, 21, 78, 8);

  static final Path _neck = Path()
    ..moveTo(42, 8)
    ..cubicTo(45, 21, 75, 21, 78, 8)
    ..cubicTo(74, 12, 46, 12, 42, 8)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 120, size.height / 112)
      ..drawPath(_body, Paint()..color = shirt);

    final outline = this.outline;
    if (outline == null || !dashed) {
      if (outline != null) canvas.drawPath(_body, _line(outline, 1.6));
      canvas
        ..drawPath(_folds, Paint()..color = shade.withValues(alpha: .07))
        ..drawPath(_sleeves, _line(text.withValues(alpha: .4), 2.6));
      if (front) {
        canvas
          ..drawPath(_neck, Paint()..color = text.withValues(alpha: .28))
          ..drawPath(_openCollar, _line(text.withValues(alpha: .55), 2.6));
      } else {
        canvas.drawPath(
          _collar,
          _line(text.withValues(alpha: .55), 3)..strokeCap = StrokeCap.round,
        );
      }
    } else {
      final paint = _line(outline, 1.6);
      for (final metric in _body.computeMetrics()) {
        for (var at = 0.0; at < metric.length; at += 9) {
          canvas.drawPath(metric.extractPath(at, at + 5), paint);
        }
      }
    }

    final firstName = this.firstName;
    if (front) {
      canvas.restore();
      return;
    }
    if (firstName == null) {
      _write(canvas, initials, size: 33, weight: FontWeight.w800, middle: 57);
    } else {
      _write(
        canvas,
        firstName.toUpperCase(),
        size: 10.5,
        weight: FontWeight.w700,
        middle: 30.5,
        spacing: .6,
        maxWidth: 50,
      );
      _write(canvas, initials, size: 34, weight: FontWeight.w800, middle: 59);
    }
    canvas.restore();
  }

  static Paint _line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round;

  void _write(
    Canvas canvas,
    String value, {
    required double size,
    required FontWeight weight,
    required double middle,
    double spacing = -1,
    double maxWidth = 56,
  }) {
    if (value.isEmpty) return;
    TextPainter layout(double fontSize) => TextPainter(
          text: TextSpan(
            text: value,
            style: textStyle.copyWith(
              color: text,
              fontSize: fontSize,
              fontWeight: weight,
              letterSpacing: spacing,
              height: 1,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();

    var painter = layout(size);
    if (painter.width > maxWidth) {
      final fitted = size * maxWidth / painter.width;
      painter.dispose();
      painter = layout(fitted);
    }
    painter
      ..paint(
        canvas,
        Offset(60 - painter.width / 2, middle - painter.height / 2),
      )
      ..dispose();
  }

  @override
  bool shouldRepaint(PlayerShirtPainter old) =>
      old.shirt != shirt ||
      old.text != text ||
      old.outline != outline ||
      old.dashed != dashed ||
      old.front != front ||
      old.initials != initials ||
      old.firstName != firstName ||
      old.textStyle != textStyle;
}
