import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/sized_text.dart';

/// Days, hours and minutes until [target]. The digits roll like an old
/// scoreboard, both as time passes and when another event is picked.
class HomeCountdown extends StatefulWidget {
  /// Letter size of the digits.
  static const digitSize = 40.0;

  final DateTime target;

  const HomeCountdown({super.key, required this.target});

  @override
  State<HomeCountdown> createState() => _HomeCountdownState();
}

class _HomeCountdownState extends State<HomeCountdown> {
  Timer? _timer;

  Duration get _remaining => widget.target.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(HomeCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) _schedule();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Ticks when the minute shown changes, not a minute after the page opened.
  void _schedule() {
    _timer?.cancel();
    final remaining = _remaining;
    if (remaining.isNegative) return;
    _timer = Timer(
      Duration(
        microseconds:
            remaining.inMicroseconds % Duration.microsecondsPerMinute + 1000,
      ),
      () {
        if (!mounted) return;
        setState(() {});
        _schedule();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final remaining = _remaining;
    if (remaining.isNegative) {
      return Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            l10n.homeEventStarted,
            style: sizedText(context, HomeCountdown.digitSize, FontWeight.w800,
                height: 1, spacing: -1.2),
          ),
        ),
      );
    }

    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;
    var place = 0;
    Widget part(int value, String unit) => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final digit in '$value'.padLeft(2, '0').split(''))
              _RollingDigit(
                digit: int.parse(digit),
                delay: Duration(milliseconds: 45 * place++),
              ),
            Padding(
              padding: const EdgeInsets.only(left: 1, bottom: 4),
              child: Text(
                unit,
                style: sizedText(context, 15, FontWeight.w700, height: 1),
              ),
            ),
          ],
        );

    return Semantics(
      header: true,
      label: l10n.homeCountdownLabel(days, hours, minutes),
      excludeSemantics: true,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            spacing: 14,
            children: [
              part(days, l10n.homeCountdownDaysUnit),
              part(hours, l10n.homeCountdownHourUnit),
              part(minutes, l10n.homeCountdownMinutesUnit),
            ],
          ),
        ),
      ),
    );
  }
}

class _RollingDigit extends StatelessWidget {
  static const _roll = Duration(milliseconds: 750);

  final int digit;
  final Duration delay;

  const _RollingDigit({required this.digit, required this.delay});

  @override
  Widget build(BuildContext context) {
    final height =
        MediaQuery.textScalerOf(context).scale(HomeCountdown.digitSize);
    final style = sizedText(context, HomeCountdown.digitSize, FontWeight.w800,
            height: 1, spacing: -1.5)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final duration = _roll + delay;

    return ClipRect(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: digit.toDouble()),
        duration:
            MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration,
        curve: Interval(
          delay.inMilliseconds / duration.inMilliseconds,
          1,
          curve: const Cubic(.3, 1.25, .45, 1),
        ),
        builder: (context, value, _) => SizedBox(
          height: height,
          child: Stack(
            children: [
              // Gives the column its width.
              Opacity(opacity: 0, child: Text('0', style: style)),
              for (var i = 0; i < 10; i++)
                if ((i - value).abs() < 1)
                  Positioned(
                    top: (i - value) * height,
                    child: Text('$i', style: style),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
