import 'package:flutter/material.dart';
import 'package:kopa/component/button/button.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/helpers/match_place.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';

/// Asks "Kommer du?" with when and where, and says what the answer led to.
///
/// [onAnswer] saves the answer and gives the player's new place, or null when
/// it could not be saved.
Future<void> showMatchAnswerSheet(
  BuildContext context, {
  required MatchDetails match,
  required bool coachPicks,
  required Future<MatchAnswer?> Function(bool going) onAnswer,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => MatchAnswerSheet(
        match: match,
        coachPicks: coachPicks,
        onAnswer: onAnswer,
      ),
    );

class MatchAnswerSheet extends StatefulWidget {
  final MatchDetails match;
  final bool coachPicks;
  final Future<MatchAnswer?> Function(bool going) onAnswer;

  const MatchAnswerSheet({
    super.key,
    required this.match,
    required this.coachPicks,
    required this.onAnswer,
  });

  @override
  State<MatchAnswerSheet> createState() => _MatchAnswerSheetState();
}

class _MatchAnswerSheetState extends State<MatchAnswerSheet> {
  /// The answer being saved, or null.
  bool? _saving;
  bool _failed = false;
  MatchAnswer? _saved;

  Future<void> _answer(bool going) async {
    if (_saving != null) return;
    setState(() {
      _saving = going;
      _failed = false;
    });
    final saved = await widget.onAnswer(going);
    if (!mounted) return;
    setState(() {
      _saving = null;
      _failed = saved == null;
      _saved = saved;
    });
    if (saved == null) return;
    // Long enough to read; a place on the waitlist says more.
    await Future<void>.delayed(
      Duration(milliseconds: saved.queuePosition == null ? 1100 : 2400),
    );
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = _saved;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        Spacing.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.of(context).track,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 20),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 212,
              minWidth: double.infinity,
            ),
            child: saved == null ? _question(context) : _done(context, saved),
          ),
        ],
      ),
    );
  }

  Widget _question(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final match = widget.match;
    final date = DateHelper.getFormattedMatchDate(match.date);
    final what = match.isTraining
        ? l10n.eventTraining
        : l10n.matchVersus(match.homeTeam ?? '?', match.awayTeam ?? '?');
    final meetingTime = match.meetingTime;
    final place = MatchPlace.of(match.location);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.coachPicks
                ? l10n.matchRsvpAvailabilityQuestion
                : l10n.matchRsvpQuestion,
            style: sizedText(context, 28, FontWeight.w800,
                height: 1.1, spacing: -.84),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$what, ${date[0].toLowerCase()}${date.substring(1)}',
          style: sizedText(context, 16, FontWeight.w400,
              height: 1.4, color: colors.textSecondary),
        ),
        const SizedBox(height: 22),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 16,
          children: [
            if (meetingTime != null)
              _Fact(
                l10n.matchFactMeet,
                DateHelper.getFormattedTime(meetingTime),
              ),
            _Fact(
              match.isTraining
                  ? l10n.matchFactTrainingStart
                  : l10n.matchFactKickOff,
              DateHelper.getFormattedTime(match.date),
            ),
            if (place.ground.isNotEmpty)
              _Fact(
                place.pitch == null ? l10n.matchFactPlace : place.ground,
                place.pitch ?? place.ground,
                flex: 27,
              ),
          ],
        ),
        const SizedBox(height: 22),
        if (_failed) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.matchAnswerSaveFailed,
              style: sizedText(context, 14, FontWeight.w600,
                  color: colors.errorForeground),
            ),
          ),
          const SizedBox(height: Spacing.sm),
        ],
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(
                flex: 10,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Button(
                    key: const ValueKey('match-answer-sheet-no'),
                    buttonText: l10n.homeAttendanceNo,
                    backgroundColor: colors.background,
                    foregroundColor: colors.dirt,
                    loading: _saving == false,
                    enabled: _saving == null,
                    onPressed: () => _answer(false),
                  ),
                ),
              ),
              Expanded(
                flex: 22,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Button(
                    key: const ValueKey('match-answer-sheet-yes'),
                    buttonText: widget.coachPicks
                        ? l10n.matchAnswerYesCanPlay
                        : l10n.homeAttendanceYes,
                    loading: _saving == true,
                    enabled: _saving == null,
                    onPressed: () => _answer(true),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _done(BuildContext context, MatchAnswer saved) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final match = widget.match;
    final out = saved.status == MatchRsvpStatus.declined;
    final position = saved.queuePosition;
    final place = match.location.trim();
    final meetingTime = match.meetingTime;
    final (title, body) = out
        ? (l10n.homeAttendanceDeclined, l10n.matchAnswerDoneOut)
        : position != null
            ? (
                l10n.matchAnswerDoneWaitlist,
                l10n.matchAnswerDoneWaitlistPlace(position),
              )
            : saved.coachPicks
                ? (
                    l10n.matchSquadAvailableTitle,
                    l10n.matchAnswerDoneAvailable,
                  )
                : (
                    l10n.homeAttendanceGoing,
                    meetingTime == null
                        ? l10n.matchAnswerDoneStart(
                            DateHelper.getFormattedTime(match.date), place)
                        : l10n.matchAnswerDoneMeet(
                            DateHelper.getFormattedTime(meetingTime), place),
                  );

    return Semantics(
      liveRegion: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - t)),
            child: child,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: Spacing.lg),
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: out ? colors.tintRed : colors.grass,
                shape: BoxShape.circle,
              ),
              child: KopaIcon(
                out ? KopaIcons.close : KopaIcons.check,
                size: 28,
                strokeWidth: 3,
                color: out ? colors.errorForeground : colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: sizedText(context, 24, FontWeight.w800, spacing: -.7),
            ),
            const SizedBox(height: 10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: sizedText(context, 16, FontWeight.w400,
                  height: 1.4, color: colors.textSecondary),
            ),
            const SizedBox(height: Spacing.lg),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final String label;
  final String value;
  final int flex;

  const _Fact(this.label, this.value, {this.flex = 20});

  @override
  Widget build(BuildContext context) => Expanded(
        flex: flex,
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: sizedText(context, 14, FontWeight.w400,
                      color: AppColors.of(context).textSecondary),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  maxLines: 1,
                  style: sizedText(context, 24, FontWeight.w800,
                      height: 1.1, spacing: -.72),
                ),
              ),
            ],
          ),
        ),
      );
}
