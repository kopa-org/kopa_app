import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:lottie/lottie.dart';

/// Kopa's hand kicking its ball, the same animation as on the splash screen:
/// shown while a whole page or card loads, and in the big buttons of the start
/// flow. Rows and small buttons keep the platform's spinner (`AppSpinner`),
/// because the drawing cannot be read that small.
class KopaLoader extends StatefulWidget {
  final double height;

  /// The colour of the hand and the ball; the splash screen's green when null.
  final Color? color;

  const KopaLoader({super.key, this.height = 100, this.color});

  @override
  State<KopaLoader> createState() => _KopaLoaderState();
}

class _KopaLoaderState extends State<KopaLoader>
    with SingleTickerProviderStateMixin {
  static const _canvas = Size(1000, 620);

  /// The part of the canvas that the hand and the ball move in.
  static const _drawing = Rect.fromLTWH(200, 78, 594, 436);

  /// The hand is gone from frame 108 of 120, with the ball back at its foot.
  /// Stopping just before makes the loop seamless.
  static const _lastFrame = 107;
  static const _loop = _lastFrame / 120;

  late final _controller = AnimationController(
    vsync: this,
    upperBound: _loop,
    duration: const Duration(milliseconds: _lastFrame * 1000 ~/ 60),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.height / _drawing.height;
    final color = widget.color;

    return Semantics(
      label: AppLocalizations.of(context)?.uiLoading,
      child: SizedBox(
        width: _drawing.width * scale,
        height: widget.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: -_drawing.left * scale,
              top: -_drawing.top * scale,
              width: _canvas.width * scale,
              height: _canvas.height * scale,
              child: Lottie.asset(
                'assets/lottie/Walk___Kick_Animation__Green_.json',
                controller: _controller,
                fit: BoxFit.fill,
                delegates: color == null
                    ? null
                    : LottieDelegates(values: [
                        ValueDelegate.color(const ['**'], value: color),
                      ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
