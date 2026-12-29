import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/app_avatar.dart';
import 'package:kopa/component/avatar/player_shirt.dart';
import 'package:kopa/component/avatar/team_shirt.dart';
import 'package:kopa/component/motion/rise.dart';
import 'package:kopa/component/player/hanging_shirt.dart';
import 'package:kopa/model/player_line.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/pages/start/start_step.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// What is on your own shirt in the start flow.
@immutable
class StartShirt {
  /// Empty until the name is typed.
  final String name;

  /// Gives the shirt its line's colour; white without one.
  final String? position;

  /// The team's badge, when the shirt turns to show its front.
  final String? team;
  final int? teamId;
  final TeamLogoDesign? teamDesign;

  /// Nobody's shirt yet: only a dashed outline.
  final bool vacant;

  const StartShirt({
    this.name = '',
    this.position,
    this.team,
    this.teamId,
    this.teamDesign,
  }) : vacant = false;

  const StartShirt.vacant()
      : name = '',
        position = null,
        team = null,
        teamId = null,
        teamDesign = null,
        vacant = true;
}

/// The picture behind the start screens. Decorative: screen readers skip it.
class StartStage extends StatelessWidget {
  final StartStep step;
  final StartShirt shirt;

  /// Below 1 on short phones, so the buttons stay on the first screen.
  final double fit;

  /// The shirt moves out of the way while the keyboard is up.
  final bool docked;

  const StartStage({
    super.key,
    required this.step,
    required this.shirt,
    required this.fit,
    required this.docked,
  });

  /// The stage starts under the top bar, at 100 on the design's page.
  static const topInDesign = 100.0;

  static Duration motion(BuildContext context, int milliseconds) =>
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : Duration(milliseconds: milliseconds);

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final pose = _pose(width);
            final hanging = step.rail && !docked;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: hanging ? _railTop : -460),
                  duration: motion(context, 750),
                  curve: settleCurve,
                  builder: (context, top, child) => Positioned(
                    left: 0,
                    right: 0,
                    top: top,
                    child: child!,
                  ),
                  child: _Rail(fit: fit, empty: step == StartStep.share),
                ),
                TweenAnimationBuilder<_Pose>(
                  tween: _PoseTween(end: pose),
                  duration: motion(context, 700),
                  curve: settleCurve,
                  builder: (context, pose, child) => Positioned(
                    left: pose.left,
                    top: pose.top,
                    width: 200 * pose.scale,
                    height: 200 * pose.scale / PlayerShirt.aspectRatio,
                    child: child!,
                  ),
                  child: AnimatedOpacity(
                    opacity: step == StartStep.waiting ? .45 : 1,
                    duration: motion(context, 300),
                    child: Hero(
                      tag: 'start-shirt',
                      transitionOnUserGestures: true,
                      child: FittedBox(
                        clipBehavior: Clip.none,
                        child: _OwnShirt(
                          shirt: shirt,
                          hanging: hanging,
                          sways: hanging &&
                              step != StartStep.login &&
                              !shirt.vacant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The top of the rail's box; the rail itself is 6 px below.
  double get _railTop =>
      ((step == StartStep.login ? 108 : 132) - topInDesign) * fit;

  _Pose _pose(double width) {
    final place = docked ? StartStep.search : step;
    if (place.docked) {
      return _Pose(
        width - 20 - 200 * place.scale,
        place.top - topInDesign,
        place.scale,
      );
    }
    final scale = place.scale * fit;
    return _Pose(
      width / 2 - 100 * scale,
      // The hook keeps its length, so a hanging shirt follows the rail.
      place.rail
          ? _railTop + 6 + 6 + (28 - 12) * fit
          : (place.top - topInDesign) * fit,
      scale,
    );
  }
}

@immutable
class _Pose {
  final double left;
  final double top;
  final double scale;

  const _Pose(this.left, this.top, this.scale);

  @override
  bool operator ==(Object other) =>
      other is _Pose &&
      other.left == left &&
      other.top == top &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(left, top, scale);
}

class _PoseTween extends Tween<_Pose> {
  _PoseTween({super.end});

  @override
  _Pose lerp(double t) => _Pose(
        begin!.left + (end!.left - begin!.left) * t,
        begin!.top + (end!.top - begin!.top) * t,
        begin!.scale + (end!.scale - begin!.scale) * t,
      );
}

/// The rail with a teammate's shirt on each side, half off the page.
class _Rail extends StatelessWidget {
  final double fit;

  /// No teammates yet: two free places.
  final bool empty;

  const _Rail({required this.fit, required this.empty});

  @override
  Widget build(BuildContext context) {
    final width = 160 * fit;
    Widget side(double direction, Widget child) => Positioned(
          left: 0,
          right: 0,
          top: 12 + 16 * fit - HangingShirt.hookHeight,
          child: Transform.translate(
            offset: Offset(168 * direction * (fit + 1) / 2, 0),
            child: Center(child: child),
          ),
        );

    return SizedBox(
      height: 220,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(left: 0, right: 0, top: 6, child: ShirtRail()),
          if (empty) ...[
            side(-1, _FreePlace(width: width)),
            side(1, _FreePlace(width: width)),
          ] else
            for (final (direction, name, position, delay) in const [
              (-1.0, 'Sofie Holm', 'centre_back', 160),
              (1.0, 'Ahmed Ali', 'striker', 320),
            ])
              side(
                direction,
                HangingShirt(
                  name: name,
                  position: position,
                  width: width,
                  showName: true,
                  delay: Duration(milliseconds: delay),
                ),
              ),
        ],
      ),
    );
  }
}

class _FreePlace extends StatelessWidget {
  final double width;

  const _FreePlace({required this.width});

  @override
  Widget build(BuildContext context) => Rise(
        delay: const Duration(milliseconds: 100),
        child: Padding(
          padding: const EdgeInsets.only(top: HangingShirt.hookHeight),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              _DashedShirt(width: width),
              const _Hook(),
            ],
          ),
        ),
      );
}

class _Hook extends StatelessWidget {
  const _Hook();

  @override
  Widget build(BuildContext context) => Positioned(
        top: -HangingShirt.hookHeight - 2,
        child: CustomPaint(
          size: const Size(24, 26),
          painter: ShirtHookPainter(AppColors.of(context).dirt),
        ),
      );
}

class _DashedShirt extends StatelessWidget {
  final double width;

  const _DashedShirt({required this.width});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return CustomPaint(
      size: Size(width, width / PlayerShirt.aspectRatio),
      painter: PlayerShirtPainter(
        shirt: AppColors.transparent,
        text: colors.dirt,
        shade: colors.black,
        outline: colors.grey5,
        initials: '',
        textStyle: const TextStyle(),
      ),
    );
  }
}

/// Your own shirt, 200 wide: dashed, white or in your line's colour, and
/// turned around to show the team's badge.
class _OwnShirt extends StatelessWidget {
  final StartShirt shirt;
  final bool hanging;
  final bool sways;

  const _OwnShirt({
    required this.shirt,
    required this.hanging,
    required this.sways,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final line = PlayerLine.of(shirt.position);
    final (fill, text) = line == PlayerLine.unknown
        ? (colors.surface, colors.dirt)
        : colors.playerLine(line);
    final name = shirt.name.trim();

    final back = shirt.vacant
        ? const _DashedShirt(width: 200)
        : TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: fill),
            duration: StartStage.motion(context, 450),
            builder: (context, fill, _) => CustomPaint(
              size: const Size(200, 200 / PlayerShirt.aspectRatio),
              painter: PlayerShirtPainter(
                shirt: fill ?? colors.surface,
                text: text,
                shade: colors.black,
                outline: line == PlayerLine.unknown ? colors.shirtEdge : null,
                dashed: false,
                initials: name.isEmpty ? '' : AppAvatar.initialsOf(name),
                firstName: name.split(RegExp(r'\s+')).first,
                textStyle: styles.bodyBold,
              ),
            ),
          );

    return _Nudge(
      // A new name or position gives the shirt a small kick.
      trigger: (shirt.position, shirt.vacant),
      sways: sways,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(end: shirt.team == null ? 0 : 1),
            duration: StartStage.motion(context, 800),
            curve: settleCurve,
            builder: (context, turn, _) {
              final showsFront = turn > .5;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 1 / 900)
                  ..rotateY(math.pi * (showsFront ? turn - 1 : turn)),
                child: showsFront
                    ? TeamShirt(
                        teamName: shirt.team ?? '',
                        teamId: shirt.teamId,
                        design: shirt.teamDesign,
                        width: 200,
                      )
                    : back,
              );
            },
          ),
          Positioned(
            top: 0,
            child: AnimatedOpacity(
              opacity: hanging ? 1 : 0,
              duration: StartStage.motion(context, 300),
              child: Transform.scale(
                // The shirt hangs at .8, the hook keeps its size.
                scale: 1.25,
                alignment: Alignment.topCenter,
                child: const SizedBox(
                  width: 24,
                  height: 0,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [_Hook()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bumps its child when [trigger] changes and lets it swing when it is hung
/// up.
class _Nudge extends StatefulWidget {
  final Object trigger;
  final bool sways;
  final Widget child;

  const _Nudge({
    required this.trigger,
    required this.sways,
    required this.child,
  });

  @override
  State<_Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<_Nudge> with TickerProviderStateMixin {
  late final _bump = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );
  late final _sway = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didUpdateWidget(_Nudge old) {
    super.didUpdateWidget(old);
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (old.trigger != widget.trigger) _bump.forward(from: 0);
    if (!old.sways && widget.sways) _sway.forward(from: 0);
  }

  @override
  void dispose() {
    _bump.dispose();
    _sway.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge([_bump, _sway]),
        builder: (context, child) {
          final t = _sway.value;
          final angle = _sway.isAnimating
              ? 7 *
                  math.pi /
                  180 *
                  math.cos(t * math.pi * 3.5) *
                  math.pow(1 - t, 1.6)
              : 0.0;
          return Transform.rotate(
            angle: angle,
            alignment: const Alignment(0, -1.24),
            child: Transform.scale(
              scale: 1 + .14 * math.sin(math.pi * _bump.value),
              child: child,
            ),
          );
        },
        child: widget.child,
      );
}
