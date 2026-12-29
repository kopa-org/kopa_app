import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/component/adaptive/app_spinner.dart';
import 'package:kopa/component/avatar/player_circle.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';

/// Who is coming, and the player's own answer, on one line.
///
/// Before an answer: "Nej" and "Jeg kommer". After: one pill with the answer
/// that switches it with a tap. Somebody who would lose a place the coach or
/// the queue gave them is asked first.
class MatchAnswerLine extends StatelessWidget {
  final MatchRsvpStatus status;

  /// The coach decides who plays, so the player is available, not signed up.
  final bool coachPicks;

  /// 1-based place on the waitlist, or null when not waiting.
  final int? queuePosition;

  /// All places are taken, so a yes means joining the waitlist.
  final bool isFull;
  final bool isSaving;

  /// A leader who does not play sees who is coming, but is not asked.
  final bool canAnswer;
  final List<({String name, String? position})> going;
  final VoidCallback? onOpenTeam;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const MatchAnswerLine({
    super.key,
    required this.status,
    required this.going,
    required this.onAccept,
    required this.onDecline,
    this.coachPicks = false,
    this.queuePosition,
    this.isFull = false,
    this.isSaving = false,
    this.canAnswer = true,
    this.onOpenTeam,
  });

  bool get _hasPlaceToLose =>
      queuePosition != null ||
      (coachPicks && status == MatchRsvpStatus.attending) ||
      (isFull && status == MatchRsvpStatus.attending);

  Future<void> _switch(BuildContext context) async {
    if (status == MatchRsvpStatus.declined) return onAccept();
    if (_hasPlaceToLose) {
      final l10n = AppLocalizations.of(context)!;
      final leave = await showAdaptiveDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog.adaptive(
          title: Text(l10n.matchAnswerLeaveTitle),
          content: Text(l10n.matchAnswerLeaveBody),
          actions: [
            AppDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.onboardingCancel),
            ),
            AppDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.matchSquadWithdraw),
            ),
          ],
        ),
      );
      if (leave != true || !context.mounted) return;
    }
    onDecline();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);

    final team = Semantics(
      button: onOpenTeam != null,
      label: l10n.matchAnswerSeeWho(going.length),
      onTap: onOpenTeam,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onOpenTeam,
        child: SizedBox(
          height: 48,
          child: Center(
            widthFactor: 1,
            child: PlayerStack(
              players: going,
              max: status == MatchRsvpStatus.pending && coachPicks ? 3 : 4,
              size: 30,
              overlap: 3,
              ringColor: colors.background,
            ),
          ),
        ),
      ),
    );
    final answer = AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, .3),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      // The old answer leaves at once; two sets of buttons on
      // top of each other are hard to hit.
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: status == MatchRsvpStatus.pending
          ? _question(context, l10n, colors)
          : _answer(context, l10n, colors),
    );

    // With large text the buttons need a line of their own to be readable.
    if (canAnswer && MediaQuery.textScalerOf(context).scale(1) > 1.25) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [team, answer],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          team,
          const SizedBox(width: 8),
          if (canAnswer)
            Expanded(
              child: Align(alignment: Alignment.centerRight, child: answer),
            ),
        ],
      ),
    );
  }

  Widget _question(
    BuildContext context,
    AppLocalizations l10n,
    AppColors colors,
  ) =>
      Row(
        key: const ValueKey('match-answer-question'),
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          _Pill(
            key: const ValueKey('match-rsvp-decline'),
            color: colors.surface,
            textColor: colors.dirt,
            text: l10n.homeAttendanceNo,
            onPressed: isSaving ? null : onDecline,
          ),
          Flexible(
            child: _Pill(
              key: const ValueKey('match-rsvp-accept'),
              color: colors.grass,
              textColor: colors.white,
              leading: isSaving
                  ? AppSpinner(radius: 8, color: colors.white)
                  : KopaIcon(
                      KopaIcons.check,
                      size: 18,
                      strokeWidth: 2.6,
                      color: colors.white,
                    ),
              text: coachPicks
                  ? l10n.matchAnswerCanPlay
                  : isFull
                      ? l10n.matchAnswerWaitlist
                      : l10n.matchAnswerComing,
              onPressed: isSaving ? null : onAccept,
            ),
          ),
        ],
      );

  Widget _answer(
    BuildContext context,
    AppLocalizations l10n,
    AppColors colors,
  ) {
    final position = queuePosition;
    final text = position != null
        ? l10n.matchAnswerWaitlist
        : switch (status) {
            MatchRsvpStatus.attending =>
              coachPicks ? l10n.matchRsvpYouAreSelected : l10n.matchAnswerIn,
            MatchRsvpStatus.notSelected => l10n.matchAnswerNotSelected,
            MatchRsvpStatus.declined => l10n.matchAnswerOut,
            _ => l10n.matchSquadAvailableStatus,
          };
    final Widget leading;
    if (isSaving) {
      leading = const AppSpinner(radius: 9);
    } else if (position != null) {
      leading = Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.tintOrange,
          shape: BoxShape.circle,
        ),
        child: Text(
          '$position',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: 15,
            height: 1,
            fontWeight: FontWeight.w800,
            color: colors.dirt,
          ),
        ),
      );
    } else if (status == MatchRsvpStatus.notSelected) {
      leading = const PlayerCircle.missing(initials: '', size: 28);
    } else {
      final declined = status == MatchRsvpStatus.declined;
      // A drawing of its own: turned down, a hand shows its back.
      leading = SvgPicture.asset(
        declined
            ? 'assets/icons/match/rsvp_thumb_down.svg'
            : 'assets/icons/match/rsvp_thumb.svg',
        key: const ValueKey('match-answer-thumb'),
        height: 34,
        colorFilter: ColorFilter.mode(
          declined ? colors.cardRed : colors.grass,
          BlendMode.srcIn,
        ),
        excludeFromSemantics: true,
      );
    }

    return _Pill(
      key: const ValueKey('match-answer-status'),
      color: colors.surface,
      textColor: colors.dirt,
      leading: leading,
      trailing: KopaIcon(KopaIcons.swap, size: 18, color: colors.dirt),
      text: text,
      semanticLabel: '$text. ${l10n.homeAttendanceChange}',
      onPressed: isSaving ? null : () => _switch(context),
    );
  }
}

class _Pill extends StatelessWidget {
  final Color color;
  final Color textColor;
  final Widget? leading;
  final Widget? trailing;
  final String text;
  final String? semanticLabel;
  final VoidCallback? onPressed;

  const _Pill({
    super.key,
    required this.color,
    required this.textColor,
    required this.text,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final styles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final leading = this.leading;
    final trailing = this.trailing;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel ?? text,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: EdgeInsets.only(
                left: leading == null ? 16 : 11,
                right: trailing == null ? 16 : 14,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 7,
                children: [
                  if (leading != null) leading,
                  Flexible(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: styles.bodyBold.copyWith(
                        fontSize: 15,
                        height: 1.2,
                        letterSpacing: 0,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
