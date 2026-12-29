import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A player as a round, coloured by the line they play in, with their
/// initials. [PlayerCircle.missing] is a player who has not answered.
class PlayerCircle extends StatelessWidget {
  final String initials;
  final String? position;
  final double size;

  /// A ring around the circle, for one that overlaps its neighbour.
  final Color? borderColor;
  final double borderWidth;
  final bool _missing;

  const PlayerCircle({
    super.key,
    required this.initials,
    this.position,
    this.size = 52,
    this.borderColor,
    this.borderWidth = 3,
  }) : _missing = false;

  PlayerCircle.forName(
    String name, {
    super.key,
    this.position,
    this.size = 52,
    this.borderColor,
    this.borderWidth = 3,
  })  : initials = AppAvatar.initialsOf(name),
        _missing = false;

  const PlayerCircle.missing({
    super.key,
    required this.initials,
    this.size = 36,
  })  : position = null,
        borderColor = null,
        borderWidth = 0,
        _missing = true;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (background, foreground) = _missing
        ? (AppColors.transparent, colors.textSecondary)
        : colors.playerLine(PlayerLine.of(position));
    final borderColor = this.borderColor;

    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: borderColor == null
            ? null
            : Border.all(
                color: borderColor,
                width: borderWidth,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
      ),
      child: Text(
        initials,
        maxLines: 1,
        // The circle does not grow with the text size, so its text cannot.
        textScaler: TextScaler.noScaling,
        style: styles.bodyBold.copyWith(
          color: foreground,
          fontSize: size * .31,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
    );

    if (!_missing) return circle;
    return CustomPaint(
      foregroundPainter: _DashedCirclePainter(colors.grey5),
      child: circle,
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;

  const _DashedCirclePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    const dashes = 14;
    const sweep = 6.283185307179586 / dashes;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = (Offset.zero & size).deflate(.75);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * .58, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter old) => old.color != color;
}

/// Overlapping circles with a "+3" at the end when there are more players
/// than fit.
class PlayerStack extends StatelessWidget {
  final List<({String name, String? position})> players;

  /// Circles before the rest become "+n".
  final int max;
  final double size;
  final double overlap;

  /// The colour behind the stack, so the rings look like gaps.
  final Color? ringColor;

  const PlayerStack({
    super.key,
    required this.players,
    this.max = 4,
    this.size = 30,
    this.overlap = 5,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final ring = ringColor ?? colors.surface;
    // "+1" would take the same room as the player it hides.
    final shown = players.length > max + 1 ? max : players.length;
    final rest = players.length - shown;
    final step = size - overlap;
    final count = shown + (rest > 0 ? 1 : 0);
    if (count == 0) return const SizedBox.shrink();

    return SizedBox(
      width: size + step * (count - 1),
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * step,
              child: PlayerCircle.forName(
                players[i].name,
                position: players[i].position,
                size: size,
                borderColor: ring,
                borderWidth: 2,
              ),
            ),
          if (rest > 0)
            Positioned(
              left: shown * step,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.surface,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '+$rest',
                  textScaler: TextScaler.noScaling,
                  style: styles.caption2.copyWith(
                    color: colors.dirt,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
