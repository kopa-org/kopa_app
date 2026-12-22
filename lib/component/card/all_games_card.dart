import 'package:kopa/l10n/current_l10n.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/avatar/team_badge_label.dart';
import 'package:kopa/component/chip/match_result_badge.dart';
import 'package:kopa/component/match/match_rsvp_card.dart';
import 'package:kopa/component/match/match_result_reminder.dart';
import 'package:kopa/helpers/date_helper.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/model/match_details.dart';
import 'package:kopa/model/team_logo_design.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

class AllGamesCard extends StatelessWidget {
  final List<MatchDetails> matches;
  final ValueChanged<MatchDetails> onMatchTap;

  /// Opens result entry straight from the overdue-result reminder. Falls back
  /// to [onMatchTap] when not set.
  final ValueChanged<MatchDetails>? onEnterResult;
  final Map<int, GlobalKey>? matchItemKeys;
  final String? ownTeamName;
  final TeamLogoDesign? ownTeamLogoDesign;
  final int? currentUserId;
  final bool currentUserPlaysMatches;
  final bool canManageTeam;

  const AllGamesCard({
    required this.matches,
    required this.onMatchTap,
    this.onEnterResult,
    this.matchItemKeys,
    this.ownTeamName,
    this.ownTeamLogoDesign,
    this.currentUserId,
    this.currentUserPlaysMatches = true,
    this.canManageTeam = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final sortedMatches = matches.toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final resolvedOwnTeamName = _inferOwnTeamName(sortedMatches, ownTeamName);

    return _MatchList(
      matches: sortedMatches,
      onMatchTap: onMatchTap,
      onEnterResult: onEnterResult ?? onMatchTap,
      matchItemKeys: matchItemKeys,
      ownTeamName: resolvedOwnTeamName,
      ownTeamLogoDesign: ownTeamLogoDesign,
      currentUserId: currentUserId,
      currentUserPlaysMatches: currentUserPlaysMatches,
      canManageTeam: canManageTeam,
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
        _MatchStatus.from(
          match,
          _OwnTeamSide.from(match, resolvedOwnTeamName),
        ).result!,
  ];
}

class _MatchList extends StatelessWidget {
  final List<MatchDetails> matches;
  final ValueChanged<MatchDetails> onMatchTap;
  final ValueChanged<MatchDetails> onEnterResult;
  final Map<int, GlobalKey>? matchItemKeys;
  final String? ownTeamName;
  final TeamLogoDesign? ownTeamLogoDesign;
  final int? currentUserId;
  final bool currentUserPlaysMatches;
  final bool canManageTeam;

  const _MatchList({
    required this.matches,
    required this.onMatchTap,
    required this.onEnterResult,
    this.matchItemKeys,
    this.ownTeamName,
    this.ownTeamLogoDesign,
    this.currentUserId,
    this.currentUserPlaysMatches = true,
    required this.canManageTeam,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: matches.indexed.expand((entry) sync* {
        final row = _GameResultRow(
          match: entry.$2,
          onTap: () => onMatchTap(entry.$2),
          onEnterResult: () => onEnterResult(entry.$2),
          ownTeamName: ownTeamName,
          ownTeamLogoDesign: ownTeamLogoDesign,
          currentUserId: currentUserId,
          currentUserPlaysMatches: currentUserPlaysMatches,
          canManageTeam: canManageTeam,
        );
        final itemKey = matchItemKeys?[entry.$2.id];

        yield itemKey == null ? row : KeyedSubtree(key: itemKey, child: row);
        if (entry.$1 != matches.length - 1) {
          yield const SizedBox(height: Spacing.sm);
        }
        if (entry.$1 == matches.length - 1) {
          yield const SizedBox(height: Spacing.lg * 3);
        }
      }).toList(),
    );
  }
}

class _GameResultRow extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback onTap;
  final VoidCallback onEnterResult;
  final String? ownTeamName;
  final TeamLogoDesign? ownTeamLogoDesign;
  final int? currentUserId;
  final bool currentUserPlaysMatches;
  final bool canManageTeam;

  const _GameResultRow({
    required this.match,
    required this.onTap,
    required this.onEnterResult,
    required this.ownTeamName,
    required this.ownTeamLogoDesign,
    required this.currentUserId,
    required this.currentUserPlaysMatches,
    required this.canManageTeam,
  });

  @override
  Widget build(BuildContext context) {
    if (match.isTraining) {
      return _TrainingEventRow(
        match: match,
        onTap: onTap,
        currentUserId: currentUserId,
      );
    }

    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final ownSide = _OwnTeamSide.from(match, ownTeamName);
    final status = _MatchStatus.from(match, ownSide);
    final attendanceBadge = _AttendanceBadge.forMatch(
      match,
      currentUserId,
      playsMatches: currentUserPlaysMatches,
    );
    final borderRadius = BorderRadius.circular(Spacing.borderRadiusSmall);
    // Once the result reminder is due, tapping anywhere on the card asks for
    // the result instead of opening the match, so it gets entered.
    final promptForResult =
        canManageTeam && match.shouldPromptForResultAt(DateTime.now());

    return Semantics(
      key: ValueKey('match-entry-${match.id}'),
      button: true,
      label: promptForResult
          ? AppLocalizations.of(context)!.matchResultReminderTitle
          : AppLocalizations.of(context)!.uiOpenMatch(match.matchName),
      child: Material(
        color: AppColors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: appColors.white,
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: appColors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: promptForResult ? onEnterResult : onTap,
            borderRadius: borderRadius,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Spacing.md, 12, 60, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  CupertinoIcons.calendar,
                                  size: 14,
                                  color: appColors.grey5,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    DateHelper.getFormattedShortWeekdayDate(
                                            match.date)
                                        .toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: appTextStyles.buttonTiny.copyWith(
                                      color: appColors.grey5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (attendanceBadge != null) ...[
                                  const SizedBox(width: 6),
                                  attendanceBadge,
                                ],
                                const SizedBox(width: 6),
                                _StatusBadge(status: status),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _GameTeamLine(
                              name: match.homeTeam ??
                                  AppLocalizations.of(context)!.matchScoreHome,
                              score: match.homeTeamScore,
                              isOwnTeam: ownSide.isHome,
                              ownTeamLogoDesign: ownTeamLogoDesign,
                            ),
                            const SizedBox(height: Spacing.sm),
                            _GameTeamLine(
                              name: match.awayTeam ??
                                  AppLocalizations.of(context)!.matchScoreAway,
                              score: match.awayTeamScore,
                              isOwnTeam: ownSide.isAway,
                              ownTeamLogoDesign: ownTeamLogoDesign,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManageTeam)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: MatchResultReminderButton(
                      match: match,
                      backgroundColor: appColors.sunset,
                      onPressed: onEnterResult,
                    ),
                  ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    child: Icon(
                      CupertinoIcons.chevron_right,
                      size: 17,
                      color: appColors.dirt,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainingEventRow extends StatelessWidget {
  final MatchDetails match;
  final VoidCallback onTap;
  final int? currentUserId;

  const _TrainingEventRow({
    required this.match,
    required this.onTap,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final l10n = AppLocalizations.of(context)!;
    final isDeclined = match.isCurrentUserAttending == false ||
        (match.attendanceDetailsList ?? []).any(
          (attendance) =>
              attendance.userDetails.id == currentUserId &&
              !attendance.isAttending,
        );
    final borderRadius = BorderRadius.circular(Spacing.borderRadiusSmall);

    return Semantics(
      key: ValueKey('training-entry-${match.id}'),
      button: true,
      label: l10n.eventOpenTraining,
      child: Material(
        color: AppColors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: appColors.white,
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: appColors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(Spacing.md, 12, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.calendar,
                              color: appColors.grey5,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                DateHelper.getFormattedShortWeekdayDate(
                                        match.date)
                                    .toUpperCase(),
                                style: appTextStyles.buttonTiny.copyWith(
                                  color: appColors.grey5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _TimeBadge(
                              time: DateHelper.getFormattedTime(match.date),
                            ),
                            if (match.isCurrentUserRegistered)
                              _AttendanceBadge.registered()
                            else if (isDeclined)
                              _AttendanceBadge.declined(),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.eventTraining,
                          style: appTextStyles.body1.copyWith(
                            color: appColors.dirt,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (match.category?.trim().isNotEmpty ?? false) ...[
                          const SizedBox(height: 2),
                          Text(
                            match.category!.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: appTextStyles.body4.copyWith(
                              color: appColors.grey5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          match.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: appTextStyles.body4.copyWith(
                            color: appColors.grey5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Spacing.sm),
                  Icon(
                    CupertinoIcons.chevron_right,
                    size: 17,
                    color: appColors.dirt,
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

class _AttendanceBadge extends StatelessWidget {
  final String label;
  final IconData icon;
  final MatchOverviewChipStatus status;

  /// The player's own status, the same as on the match page. Null when there
  /// is nothing to say: no answer yet, or only "available" for a match that
  /// has been played or for somebody who does not play.
  static _AttendanceBadge? forMatch(
    MatchDetails match,
    int? userId, {
    required bool playsMatches,
  }) {
    final status = matchRsvpStatusFor(match, userId ?? -1);
    if (status == MatchRsvpStatus.pending) return null;
    if (status.isAvailable &&
        (!playsMatches || !match.date.isAfter(DateTime.now()))) {
      return null;
    }

    final (icon, chip) = switch (status) {
      MatchRsvpStatus.attending => (
          CupertinoIcons.check_mark,
          MatchOverviewChipStatus.success,
        ),
      MatchRsvpStatus.declined => (
          CupertinoIcons.xmark,
          MatchOverviewChipStatus.error,
        ),
      MatchRsvpStatus.notSelected => (
          CupertinoIcons.minus,
          MatchOverviewChipStatus.info,
        ),
      _ => (CupertinoIcons.clock, MatchOverviewChipStatus.info),
    };
    return _AttendanceBadge._(
      status.shortLabel(currentL10n, coachPicks: match.coachPicksTeam),
      icon,
      chip,
    );
  }

  const _AttendanceBadge._(this.label, this.icon, this.status);

  _AttendanceBadge.registered()
      : label = currentL10n.matchDetailsRsvpRegistered,
        icon = CupertinoIcons.check_mark,
        status = MatchOverviewChipStatus.success;

  _AttendanceBadge.declined()
      : label = currentL10n.uiDeclined,
        icon = CupertinoIcons.xmark,
        status = MatchOverviewChipStatus.error;

  @override
  Widget build(BuildContext context) {
    return MatchOverviewChip(
      label: label,
      icon: icon,
      status: status,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final _MatchStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final result = status.result;
    if (result != null) {
      return MatchResultBadge(result: result);
    }

    if (status.chipStatus == MatchOverviewChipStatus.info) {
      return _TimeBadge(time: status.label!);
    }

    return MatchOverviewChip(
      label: status.label!,
      status: status.chipStatus!,
    );
  }
}

class _TimeBadge extends StatelessWidget {
  final String time;

  const _TimeBadge({required this.time});

  @override
  Widget build(BuildContext context) {
    return MatchOverviewChip(
      label: time,
      status: MatchOverviewChipStatus.info,
    );
  }
}

class _GameTeamLine extends StatelessWidget {
  final String name;
  final int? score;
  final bool isOwnTeam;
  final TeamLogoDesign? ownTeamLogoDesign;

  const _GameTeamLine({
    required this.name,
    required this.score,
    required this.isOwnTeam,
    this.ownTeamLogoDesign,
  });

  @override
  Widget build(BuildContext context) {
    final appTextStyles =
        Theme.of(context).extension<AppTextStyles>() ?? AppTextStyles.light;
    final appColors =
        Theme.of(context).extension<AppColors>() ?? AppColors.light;

    return Row(
      children: [
        Expanded(
          child: TeamBadgeLabel(
            teamName: name,
            teamId: stableTeamSeed(name),
            logoDesign: isOwnTeam ? ownTeamLogoDesign : null,
            radius: 10,
            badgePadding: 2,
            isHighlighted: isOwnTeam,
            labelStyle: appTextStyles.body4.copyWith(
              color: isOwnTeam ? appColors.dirt : appColors.grey5,
              fontWeight: isOwnTeam ? FontWeight.w900 : FontWeight.w600,
            ),
            layout: TeamBadgeLabelLayout.horizontal,
          ),
        ),
        if (score != null) ...[
          const SizedBox(width: Spacing.sm),
          SizedBox(
            width: 24,
            child: Text(
              '$score',
              textAlign: TextAlign.end,
              style: appTextStyles.subtitle2.copyWith(
                color: appColors.dirt,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MatchStatus {
  final String? label;
  final MatchOverviewChipStatus? chipStatus;
  final MatchResultStatus? result;

  const _MatchStatus({
    this.label,
    this.chipStatus,
    this.result,
  });

  factory _MatchStatus.from(
    MatchDetails match,
    _OwnTeamSide ownSide,
  ) {
    if (!match.hasMatchBeenPlayed) {
      return _MatchStatus(
        label: DateHelper.getFormattedTime(match.date),
        chipStatus: MatchOverviewChipStatus.info,
      );
    }

    if (!match.hasFinalScore) {
      return _MatchStatus(
        label: currentL10n.uiFinished,
        chipStatus: MatchOverviewChipStatus.success,
      );
    }

    final teamScore =
        ownSide.isAway ? match.awayTeamScore! : match.homeTeamScore!;
    final opponentScore =
        ownSide.isAway ? match.homeTeamScore! : match.awayTeamScore!;

    if (teamScore == opponentScore) {
      return const _MatchStatus(result: MatchResultStatus.draw);
    }

    return _MatchStatus(
      result: MatchResultStatus.fromScores(
        teamScore: teamScore,
        opponentScore: opponentScore,
      ),
    );
  }
}

enum _OwnTeamSide {
  home,
  away;

  bool get isHome => this == _OwnTeamSide.home;
  bool get isAway => this == _OwnTeamSide.away;

  factory _OwnTeamSide.from(MatchDetails match, String? ownTeamName) {
    return match.isOwnTeamHome(ownTeamName)
        ? _OwnTeamSide.home
        : _OwnTeamSide.away;
  }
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
