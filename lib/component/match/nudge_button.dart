import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// "Skub": reminds the players who have not answered. The bell rings on a
/// tap, and the button says "Sendt" once the reminder is out.
class NudgeButton extends StatefulWidget {
  /// A reminder went out recently, so there is nothing to tap.
  final bool isSent;

  /// Sends the reminder; the caller reports a failure.
  final Future<void> Function() onPressed;

  const NudgeButton({super.key, required this.isSent, required this.onPressed});

  @override
  State<NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<NudgeButton>
    with SingleTickerProviderStateMixin {
  late final _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  static double _degrees(double value) => value * math.pi / 180;

  late final _angle = TweenSequence([
    for (final (from, to, weight) in const [
      (0.0, 18.0, 20.0),
      (18.0, -14.0, 25.0),
      (-14.0, 8.0, 25.0),
      (8.0, 0.0, 30.0),
    ])
      TweenSequenceItem(
        tween: Tween(begin: _degrees(from), end: _degrees(to)),
        weight: weight,
      ),
  ]).animate(CurvedAnimation(parent: _ring, curve: Curves.easeOut));

  bool _isSending = false;

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending) return;
    setState(() => _isSending = true);
    if (!MediaQuery.disableAnimationsOf(context)) _ring.forward(from: 0);
    try {
      await widget.onPressed();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final isSent = widget.isSent;
    final foreground = isSent ? colors.textSecondary : colors.white;
    final onTap = isSent || _isSending ? null : _send;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: isSent ? l10n.matchTeamNudged : l10n.matchTeamNudgeLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: isSent ? colors.background : colors.dirt,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.only(left: 12, right: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  AnimatedBuilder(
                    animation: _angle,
                    builder: (_, child) => Transform.rotate(
                      angle: _angle.value,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                    child: KopaIcon(
                      KopaIcons.bell,
                      size: 20,
                      color: foreground,
                    ),
                  ),
                  Text(
                    isSent ? l10n.matchTeamNudged : l10n.matchTeamNudge,
                    maxLines: 1,
                    style: styles.bodyBold.copyWith(
                      fontSize: 14,
                      height: 1.2,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
