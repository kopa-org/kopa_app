import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/pages/start/start_stage.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// A place on the pitch to choose. Several places can share a position: the
/// server knows no left or right.
@immutable
class StartPosition {
  final String id;
  final String shortLabel;
  final String label;

  /// The server's name for the position.
  final String value;

  /// The middle of the place, as a part of the pitch.
  final double x;
  final double y;

  const StartPosition(
    this.id,
    this.shortLabel,
    this.label,
    this.value,
    this.x,
    this.y,
  );

  static List<StartPosition> of(
    AppLocalizations l10n, {
    required bool elevenAside,
  }) =>
      elevenAside
          ? [
              StartPosition('st', 'ST', l10n.uiStriker, 'striker', .5, .13),
              StartPosition('vw', l10n.uiPositionShortLeftWing,
                  l10n.uiPositionLeftWing, 'wing', .17, .23),
              StartPosition('hw', l10n.uiPositionShortRightWing,
                  l10n.uiPositionRightWing, 'wing', .83, .23),
              StartPosition('vm', l10n.uiPositionShortLeftMidfield,
                  l10n.uiPositionLeftMidfield, 'midfield', .2, .47),
              StartPosition('cm', 'CM', l10n.uiPositionCentralMidfield,
                  'midfield', .5, .44),
              StartPosition('hm', l10n.uiPositionShortRightMidfield,
                  l10n.uiPositionRightMidfield, 'midfield', .8, .47),
              StartPosition('vb', l10n.uiPositionShortLeftBack,
                  l10n.uiPositionLeftBack, 'back_wingback', .13, .7),
              StartPosition('cb-left', 'CB', l10n.uiPositionCentreBack,
                  'centre_back', .36, .69),
              StartPosition('cb-right', 'CB', l10n.uiPositionCentreBack,
                  'centre_back', .64, .69),
              StartPosition('hb', l10n.uiPositionShortRightBack,
                  l10n.uiPositionRightBack, 'back_wingback', .87, .7),
              StartPosition('mv', l10n.uiPositionShortGoalkeeper,
                  l10n.uiGoalkeeper, 'goalkeeper', .5, .87),
            ]
          : [
              StartPosition('st', 'ST', l10n.uiStriker, 'striker', .5, .143),
              StartPosition('vw', l10n.uiPositionShortLeftWing,
                  l10n.uiPositionLeftWing, 'wing', .18, .301),
              StartPosition('hw', l10n.uiPositionShortRightWing,
                  l10n.uiPositionRightWing, 'wing', .82, .301),
              StartPosition('cm', 'CM', l10n.uiPositionCentralMidfield,
                  'midfield', .5, .485),
              StartPosition('vb', l10n.uiPositionShortLeftBack,
                  l10n.uiPositionLeftBack, 'back_wingback', .22, .679),
              StartPosition('hb', l10n.uiPositionShortRightBack,
                  l10n.uiPositionRightBack, 'back_wingback', .78, .679),
              StartPosition('mv', l10n.uiPositionShortGoalkeeper,
                  l10n.uiGoalkeeper, 'goalkeeper', .5, .862),
            ];
}

/// The white pitch where you tap your place.
class StartPitch extends StatelessWidget {
  final bool elevenAside;
  final StartPosition? selected;
  final ValueChanged<StartPosition> onChanged;

  const StartPitch({
    super.key,
    required this.elevenAside,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    // The safe area is already taken out of the page's own MediaQuery.
    final media = MediaQueryData.fromView(View.of(context));
    // Short phones get a flatter pitch, so the button needs no scrolling.
    final height =
        (media.size.height - media.padding.vertical - 326).clamp(300.0, 392.0);
    final spot = elevenAside ? 52.0 : 60.0;

    return Column(
      children: [
        Container(
          height: height,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => CustomPaint(
              painter: _PitchLines(colors.grass.withValues(alpha: .4)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final place in StartPosition.of(
                    l10n,
                    elevenAside: elevenAside,
                  ))
                    Positioned(
                      left: constraints.maxWidth * place.x - spot / 2,
                      top: height * place.y - spot / 2,
                      child: _Spot(
                        key: ValueKey('position-${place.id}'),
                        place: place,
                        size: spot,
                        selected: place.id == selected?.id,
                        onTap: () => onChanged(place),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Semantics(
          liveRegion: true,
          child: Text(
            selected?.label ?? l10n.startPositionHint,
            textAlign: TextAlign.center,
            style: styles.sectionHeader.copyWith(
              height: 1.2,
              color: selected == null ? colors.textSecondary : colors.dirt,
            ),
          ),
        ),
      ],
    );
  }
}

class _Spot extends StatelessWidget {
  final StartPosition place;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  const _Spot({
    super.key,
    required this.place,
    required this.size,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final (fill, text) = selected
        ? colors.playerLine(PlayerLine.of(place.value))
        : (colors.background, colors.dirt);

    return Semantics(
      button: true,
      selected: selected,
      label: place.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: StartStage.motion(context, 200),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fill,
            boxShadow: [
              if (selected) ...[
                BoxShadow(color: colors.dirt, spreadRadius: 6),
                BoxShadow(color: colors.surface, spreadRadius: 3),
              ],
            ],
          ),
          child: Text(
            place.shortLabel,
            textScaler:
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
            style: styles.sectionHeader.copyWith(
              fontSize: 16,
              height: 1,
              letterSpacing: 0,
              color: text,
            ),
          ),
        ),
      ),
    );
  }
}

class _PitchLines extends CustomPainter {
  final Color color;

  const _PitchLines(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final field = (Offset.zero & size).deflate(8);
    final center = field.center;
    final box = Size(field.width * .482, field.height * .207);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(field, const Radius.circular(6)),
        line,
      )
      ..drawLine(field.centerLeft, field.centerRight, line)
      ..drawCircle(center, 42, line)
      ..drawRect(
        Offset(center.dx - box.width / 2, field.top) & box,
        line,
      )
      ..drawRect(
        Offset(center.dx - box.width / 2, field.bottom - box.height) & box,
        line,
      );
  }

  @override
  bool shouldRepaint(_PitchLines old) => old.color != color;
}
