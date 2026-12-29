import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_avatar.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/component/button/orange_pill.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/icon/kopa_icon.dart';
import 'package:kopa/component/match/match_outcome_text.dart';
import 'package:kopa/helpers/match_rsvp_status.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/helpers/match_answer.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/sized_text.dart';
import 'package:kopa/theme/spacing.dart';

/// The team's matches and trainings, earliest first, split by today's date.
class AllGamesCard extends StatelessWidget {
  final List<MatchDetails> matches;
  final ValueChanged<MatchDetails> onMatchTap;

  /// Asks the player whether they come. Null while looking at a finished
  /// season.
  final ValueChanged<MatchDetails>? onAnswer;

  /// Enters the result of a match that is over. Everybody on the team may.
  final ValueChanged<MatchDetails>? onEnterResult;
  final Map<int, GlobalKey>? matchItemKeys;
  final String? ownTeamName;
  final TeamLogoDesign? ownTeamLogoDesign;
  final int? currentUserId;
  final bool currentUserPlaysMatches;

  /// Marks where today is in the list.
  final bool showToday;

  const AllGamesCard({
    required this.matches,
    required this.onMatchTap,
    this.onAnswer,
    this.onEnterResult,
    this.matchItemKeys,
    this.ownTeamName,
    this.ownTeamLogoDesign,
    this.currentUserId,
    this.currentUserPlaysMatches = true,
    this.showToday = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final sortedMatches = matches.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final resolvedOwnTeamName = _inferOwnTeamName(sortedMatches, ownTeamName);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstFromToday =
        sortedMatches.indexWhere((match) => !match.date.isBefore(today));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Spacing.sm,
      children: [
        for (final (i, match) in sortedMatches.indexed) ...[
          if (showToday && i == firstFromToday) const _TodayDivider(),
          GameCard(
            key: matchItemKeys?[match.id],
            match: match,
            onTap: () => onMatchTap(match),
            onAnswer: onAnswer == null ? null : () => onAnswer!(match),
            onEnterResult:
                onEnterResult == null ? null : () => onEnterResult!(match),
            ownTeamName: resolvedOwnTeamName,
            ownTeamLogoDesign: ownTeamLogoDesign,
            currentUserId: currentUserId,
            currentUserPlaysMatches: currentUserPlaysMatches,
          ),
        ],
      ],
    );
  }
}

/// Results from the own team's point of view for every match with a final
/// score, using the same own-team detection as [AllGamesCard].
List<MatchResultStatus> ownTeamResults(
  List<MatchDetails> matches,
  String? ownTeamName,
) {
  final sortedMatches = matches.toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final resolvedOwnTeamName = _inferOwnTeamName(sortedMatches, ownTeamName);

  return [
    for (final match in sortedMatches)
      if (match.hasMatchBeenPlayed)
        if (match.scoresFor(resolvedOwnTeamName) case final scores?)
          scores.own == scores.opponent
              ? MatchResultStatus.draw
              : MatchResultStatus.fromScores(
                  teamScore: scores.own,
                  opponentScore: scores.opponent,
                ),
  ];
}

class _TodayDivider extends StatelessWidget {
  const _TodayDivider();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final date = DateHelper.getFormattedMatchDate(DateTime.now());
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
      child: Semantics(
        header: true,
        child: Text(
          // The weekday says nothing new about today.
          l10n.matchListToday(date.substring(date.indexOf(' ') + 1)),
          key: const ValueKey('match-list-today'),
          style: sizedText(context, 14, FontWeight.w700),
        ),
      ),
    );
  }
}

/// One match or training: when, who, and either the result, the way to enter
/// it, or the time and the player's own answer.
class GameCard extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback onTap;
  final VoidCallback? onAnswer;
  final VoidCallback? onEnterResult;
  final String? ownTeamName;
  final TeamLogoDesign? ownTeamLogoDesign;
  final int? currentUserId;
  final bool currentUserPlaysMatches;

  const GameCard({
    super.key,
    required this.match,
    required this.onTap,
    this.onAnswer,
    this.onEnterResult,
    this.ownTeamName,
    this.ownTeamLogoDesign,
    this.currentUserId,
    this.currentUserPlaysMatches = true,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppColors.of(context);
    final now = DateTime.now();
    final needsResult = match.shouldPromptForResultAt(now);
    final answer = MatchAnswer.of(match, currentUserId ?? -1);
    final asked = match.isTraining || currentUserPlaysMatches;
    final faded = !match.hasMatchBeenPlayed &&
        !needsResult &&
        asked &&
        answer.status == MatchRsvpStatus.declined;
    final lineHeight = MediaQuery.textScalerOf(context).scale(20.0);
    final radius = BorderRadius.circular(Spacing.borderRadius);

    return Semantics(
      key: ValueKey(
        '${match.isTraining ? 'training' : 'match'}-entry-${match.id}',
      ),
      container: true,
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                button: true,
                label: match.isTraining
                    ? l10n.eventOpenTraining
                    : l10n.uiOpenMatch(match.matchName),
                child: InkWell(onTap: onTap),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 10 + lineHeight + 6, 16, 12),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: IgnorePointer(
                      child: match.isTraining
                          ? _training(context, l10n)
                          : _teams(context, faded: faded),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      alignment: Alignment.centerRight,
                      child: match.hasMatchBeenPlayed
                          ? IgnorePointer(child: _score(context))
                          : needsResult
                              ? onEnterResult == null
                                  ? null
                                  : OrangePill(
                                      key: ValueKey(
                                          'match-enter-result-${match.id}'),
                                      text: l10n.matchListResult,
                                      semanticLabel:
                                          l10n.matchResultReminderTitle,
                                      onPressed: onEnterResult!,
                                    )
                              : IgnorePointer(
                                  child: _time(context, l10n, faded: faded),
                                ),
                    ),
                  ),
                ],
              ),
            ),
            // Above the rest, so the answer can be taller to tap than the
            // line of text it stands on.
            Positioned(
              top: 0,
              left: 16,
              right: 8,
              height: math.max(48, lineHeight + 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: IgnorePointer(
                      child: SizedBox(
                        height: lineHeight + 20,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _date(l10n, now),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sizedText(context, 14, FontWeight.w600,
                                color: colors.textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (match.hasMatchBeenPlayed)
                    _HeaderEnd(
                      lineHeight: lineHeight,
                      child: MatchOutcomeText(
                        match: match,
                        ownTeam: ownTeamName,
                      ),
                    )
                  else if (!needsResult && asked)
                    _answer(context, l10n, answer, lineHeight,
                        canChange: match.date.isAfter(now)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _date(AppLocalizations l10n, DateTime now) {
    final date = DateHelper.getFormattedShortWeekdayDate(match.date);
    final days = DateUtils.dateOnly(match.date)
        .difference(DateUtils.dateOnly(now))
        .inHours;
    // Counted in hours, as a day is 23 or 25 of them when the clocks change.
    return switch ((days / 24).round()) {
      0 => l10n.matchListToday(date),
      1 => l10n.matchListTomorrow(date),
      _ => '${date[0].toUpperCase()}${date.substring(1)}',
    };
  }

  Widget _answer(
    BuildContext context,
    AppLocalizations l10n,
    MatchAnswer answer,
    double lineHeight, {
    required bool canChange,
  }) {
    final colors = AppColors.of(context);
    final onAnswer = canChange ? this.onAnswer : null;
    final waiting = answer.queuePosition != null ||
        (match.usesWaitlist &&
            answer.status == MatchRsvpStatus.attending &&
            match.isCurrentUserSelected == null);

    if (waiting) {
      return _HeaderEnd(
        lineHeight: lineHeight,
        child: _AnswerText(
          text: l10n.matchAnswerWaitlist,
          color: colors.warningForeground,
        ),
      );
    }

    switch (answer.status) {
      case MatchRsvpStatus.pending:
        if (onAnswer == null) return const SizedBox.shrink();
        final question = answer.coachPicks
            ? l10n.matchRsvpAvailabilityQuestion
            : l10n.matchRsvpQuestion;
        return _HeaderEnd(
          key: ValueKey('match-answer-${match.id}'),
          lineHeight: lineHeight,
          onTap: onAnswer,
          semanticLabel: question,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.tintOrange,
              borderRadius: BorderRadius.circular(Spacing.borderRadiusFull),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(
                question,
                maxLines: 1,
                style: sizedText(context, 14, FontWeight.w700, height: 1.1),
              ),
            ),
          ),
        );
      case MatchRsvpStatus.declined:
        return _HeaderEnd(
          key: ValueKey('match-answer-${match.id}'),
          lineHeight: lineHeight,
          onTap: onAnswer,
          semanticLabel:
              '${l10n.homeAttendanceDeclined}. ${l10n.homeAttendanceChange}',
          child: _AnswerText(
            icon: KopaIcons.close,
            text: l10n.matchAnswerOut,
            color: colors.errorForeground,
          ),
        );
      case MatchRsvpStatus.notSelected:
        return _HeaderEnd(
          lineHeight: lineHeight,
          child: _AnswerText(
            text: l10n.matchAnswerNotSelected,
            color: colors.textSecondary,
          ),
        );
      case MatchRsvpStatus.attending:
      case MatchRsvpStatus.available:
      case MatchRsvpStatus.awaitingSelection:
        // Being available means nothing once the match has begun.
        if (answer.status.isAvailable && !canChange) {
          return const SizedBox.shrink();
        }
        return _HeaderEnd(
          lineHeight: lineHeight,
          child: _AnswerText(
            icon: KopaIcons.check,
            text: answer.status.shortLabel(l10n, coachPicks: answer.coachPicks),
            color: colors.successForeground,
          ),
        );
    }
  }

  Widget _teams(BuildContext context, {required bool faded}) {
    final colors = AppColors.of(context);
    final ownIsHome = match.isOwnTeamHome(ownTeamName);
    final home = match.homeTeamScore;
    final away = match.awayTeamScore;

    Widget team(String name, {required bool own, required bool strong}) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 24),
          child: Row(
            spacing: 10,
            children: [
              ExcludeSemantics(
                child: Opacity(
                  opacity: faded ? .5 : 1,
                  child: TeamAvatar(
                    teamName: name,
                    teamId: stableTeamSeed(name),
                    logoDesign: own ? ownTeamLogoDesign : null,
                    radius: 12,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sizedText(
                    context,
                    16,
                    strong ? FontWeight.w700 : FontWeight.w500,
                    color: faded ? colors.textSecondary : colors.dirt,
                  ),
                ),
              ),
            ],
          ),
        );

    final played = home != null && away != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        team(
          match.homeTeam ?? '?',
          own: ownIsHome,
          strong: played ? home >= away : ownIsHome,
        ),
        team(
          match.awayTeam ?? '?',
          own: !ownIsHome,
          strong: played ? away >= home : !ownIsHome,
        ),
      ],
    );
  }

  Widget _score(BuildContext context) {
    final home = match.homeTeamScore!;
    final away = match.awayTeamScore!;
    final line = MediaQuery.textScalerOf(context).scale(16 * 1.2);

    Widget goals(int own, int other) => SizedBox(
          height: math.max(24, line),
          child: Center(
            child: Text(
              '$own',
              style: sizedText(
                context,
                20,
                own >= other ? FontWeight.w800 : FontWeight.w500,
                height: 1,
              ).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [goals(home, away), goals(away, home)],
    );
  }

  Widget _time(
    BuildContext context,
    AppLocalizations l10n, {
    required bool faded,
  }) {
    final colors = AppColors.of(context);
    final meetingTime = match.meetingTime;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 2,
      children: [
        Text(
          DateHelper.getFormattedTime(match.date),
          style: sizedText(context, 22, FontWeight.w800,
              height: 1.1,
              spacing: -.7,
              color: faded ? colors.textSecondary : colors.dirt),
        ),
        if (meetingTime != null)
          Text(
            l10n.matchListMeet(DateHelper.getFormattedTime(meetingTime)),
            style: sizedText(context, 14, FontWeight.w400,
                height: 1.4, color: colors.textSecondary),
          ),
      ],
    );
  }

  Widget _training(BuildContext context, AppLocalizations l10n) {
    final category = match.category?.trim() ?? '';
    final details = [
      if (category.isNotEmpty) category,
      if (match.location.trim().isNotEmpty) match.location.trim(),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          l10n.eventTraining,
          style: sizedText(context, 16, FontWeight.w700, height: 1.5),
        ),
        if (details.isNotEmpty)
          Text(
            details,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: sizedText(context, 14, FontWeight.w400,
                height: 1.4, color: AppColors.of(context).textSecondary),
          ),
      ],
    );
  }
}

/// The end of the card's first line, centred on the text, with the full
/// height to tap when it is a button.
class _HeaderEnd extends StatelessWidget {
  final double lineHeight;
  final VoidCallback? onTap;

  /// What the button is called; needed with [onTap].
  final String? semanticLabel;
  final Widget child;

  const _HeaderEnd({
    super.key,
    required this.lineHeight,
    required this.child,
    this.onTap,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Align(
        widthFactor: 1,
        alignment: Alignment.topRight,
        child: SizedBox(
          height: lineHeight + 20,
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
    if (onTap == null) return IgnorePointer(child: content);
    return Semantics(
      button: true,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class _AnswerText extends StatelessWidget {
  final KopaIcons? icon;
  final String text;
  final Color color;

  const _AnswerText({this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (icon case final icon?)
            KopaIcon(icon, size: 16, strokeWidth: 2.6, color: color),
          Text(
            text,
            style: sizedText(context, 14, FontWeight.w700, color: color),
          ),
        ],
      );
}

String? _normalizeTeamName(String? value) {
  final normalized = value?.trim().toLowerCase();
  return normalized == null || normalized.isEmpty ? null : normalized;
}

String? _inferOwnTeamName(List<MatchDetails> matches, String? fallbackName) {
  if (matches.length < 2) {
    return fallbackName;
  }

  final appearancesByTeam = <String, ({String displayName, int count})>{};

  for (final match in matches) {
    final namesInMatch = <String, String>{};
    for (final name in [match.homeTeam, match.awayTeam]) {
      final normalized = _normalizeTeamName(name);
      if (normalized != null) {
        namesInMatch[normalized] = name!.trim();
      }
    }

    for (final entry in namesInMatch.entries) {
      final previous = appearancesByTeam[entry.key];
      appearancesByTeam[entry.key] = (
        displayName: previous?.displayName ?? entry.value,
        count: (previous?.count ?? 0) + 1,
      );
    }
  }

  final commonTeams = appearancesByTeam.values
      .where((team) => team.count == matches.length)
      .toList(growable: false);

  if (commonTeams.length == 1) {
    return commonTeams.single.displayName;
  }

  return fallbackName;
}
