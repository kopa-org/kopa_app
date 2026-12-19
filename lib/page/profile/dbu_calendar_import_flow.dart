import 'dart:convert';

import 'package:kopa/l10n/current_l10n.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/profile/dbu_next_season_dialog.dart';
import 'package:kopa/page/profile/dbu_team_search_page.dart';
import 'package:kopa/repository/team_dbu_repository.dart';
import 'package:kopa/repository/team_season_repository.dart';
import 'package:kopa/repository/users_repository.dart';
import 'package:kopa/utils/app_analytics.dart';

enum _CalendarImportMode { updateActiveSeason, startNewSeason }

/// What the user answered about the suggested DBU pool(s).
class _PublicChoice {
  final DbuPublicClubTeam? team;
  final bool searchManually;

  const _PublicChoice.team(DbuPublicClubTeam this.team)
      : searchManually = false;
  const _PublicChoice.searchManually()
      : team = null,
        searchManually = true;
}

class DbuCalendarImportFlow {
  /// Imports a DBU match schedule, optionally as a new Kopa season.
  ///
  /// The season-over screen passes [startNewSeason] to skip the "new season
  /// or update?" question, plus either the [candidate] it already found on
  /// DBU (imported directly) or [skipSuggestion] when the manager overrides
  /// the detection and wants to pick the season on Mit DBU themselves.
  static Future<String?> run(
    BuildContext context, {
    required int? teamId,
    bool startNewSeason = false,
    DbuNextSeasonCandidate? candidate,
    bool skipSuggestion = false,
  }) async {
    final mode = await _chooseImportMode(
      context,
      teamId,
      preferNewSeason: startNewSeason,
    );
    if (!context.mounted || mode == null) {
      return null;
    }

    Map<String, dynamic>? resultData = candidate?.toImportContext();
    if (candidate != null) {
      AppAnalytics.logEvent('dbu_next_season_used');
    }

    // Starting a new season: first try to find the next DBU pool from the one
    // the team just played (e.g. autumn league -> VinterBOLD), skipping the
    // Mit DBU webview when we find it.
    if (resultData == null &&
        !skipSuggestion &&
        mode == _CalendarImportMode.startNewSeason &&
        teamId != null) {
      final suggestion = await DbuNextSeasonDialog.show(
        context,
        teamId: teamId,
      );
      if (!context.mounted || suggestion.action == DbuNextSeasonAction.cancel) {
        return null;
      }

      final suggested = suggestion.candidate;
      if (suggestion.action == DbuNextSeasonAction.useCandidate &&
          suggested != null) {
        AppAnalytics.logEvent('dbu_next_season_used');
        resultData = suggested.toImportContext();
      }
    }

    if (resultData == null) {
      AppAnalytics.logEvent(
        'dbu_webview_opened',
        parameters: {
          'start_new_season': mode == _CalendarImportMode.startNewSeason,
        },
      );
      final result = await context.push<String>(AppRouter.dbuWebview);
      if (!context.mounted || result == null) {
        return null;
      }

      resultData = _decodeResult(result);
      if (resultData['dbuTeamId'] == null || resultData['dbuPoolId'] == null) {
        resultData = await resolvePublicFallback(context, resultData);
        if (!context.mounted || resultData.isEmpty) {
          return null;
        }
      }
    }

    if (mode == _CalendarImportMode.startNewSeason) {
      if (!context.mounted) {
        return null;
      }

      if (teamId == null) {
        throw Exception('Du er ikke tilknyttet et hold.');
      }

      final seasonStarted = await _startSeasonWithUnsettledWarning(
        context,
        teamId: teamId,
        startsOn: DateTime.now(),
        name: _seasonName(resultData),
      );
      if (!seasonStarted) {
        return null;
      }
    }

    await UsersRepository.syncDbuMatchProgram(resultData);

    return mode == _CalendarImportMode.startNewSeason
        ? currentL10n.uiANewSeasonHasStartedAnd
        : currentL10n.uiTheMatchScheduleHasBeenUpdated;
  }

  static Future<_CalendarImportMode?> _chooseImportMode(
    BuildContext context,
    int? teamId, {
    bool preferNewSeason = false,
  }) async {
    if (teamId == null) {
      return _CalendarImportMode.updateActiveSeason;
    }

    final seasons = await TeamSeasonRepository.getSeasons(teamId);
    final hasActiveSeason = seasons.any((season) => season.isActive);
    if (!hasActiveSeason || !context.mounted) {
      return _CalendarImportMode.updateActiveSeason;
    }
    if (preferNewSeason) {
      return _CalendarImportMode.startNewSeason;
    }

    final startNewSeason = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.uiStartNewSeason),
        content: Text(
          AppLocalizations.of(context)!.uiNewSeasonBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: Text(AppLocalizations.of(context)!.fineBoxDeleteCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.uiUpdateCurrent),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.uiStartNewSeason2),
          ),
        ],
      ),
    );

    if (startNewSeason == null) {
      return null;
    }

    return startNewSeason
        ? _CalendarImportMode.startNewSeason
        : _CalendarImportMode.updateActiveSeason;
  }

  static Future<bool> _startSeasonWithUnsettledWarning(
    BuildContext context, {
    required int teamId,
    required DateTime startsOn,
    required String name,
  }) async {
    try {
      await TeamSeasonRepository.startSeason(
        teamId: teamId,
        startsOn: startsOn,
        name: name,
      );
      return true;
    } on UnsettledMatchesWarning catch (warning) {
      if (!context.mounted) {
        return false;
      }

      final proceed = await _confirmUnsettledMatches(context, warning);
      if (proceed != true) {
        return false;
      }

      await TeamSeasonRepository.startSeason(
        teamId: teamId,
        startsOn: startsOn,
        name: name,
        allowUnsettledMatches: true,
      );
      return true;
    }
  }

  static Future<bool?> _confirmUnsettledMatches(
    BuildContext context,
    UnsettledMatchesWarning warning,
  ) {
    final count = warning.unsettledMatchesCount;
    final matchLabel = count == 1
        ? AppLocalizations.of(context)!.uiMatchSingular
        : AppLocalizations.of(context)!.uiMatchPlural;

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.uiMissingResults),
        content: Text(
          AppLocalizations.of(context)!.uiMissingResultsBody(count, matchLabel),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AppLocalizations.of(context)!.uiGoBack),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AppLocalizations.of(context)!.uiStartAnyway),
          ),
        ],
      ),
    );
  }

  static Map<String, dynamic> _decodeResult(String result) {
    try {
      final decoded = jsonDecode(result);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}

    return {};
  }

  /// Resolves Mit DBU's club/team/leader labels to a public DBU pool, asking
  /// the user when several match. [legacyCandidateTitles] renders the popup
  /// as app versions before the fix did (debug import simulation only).
  static Future<Map<String, dynamic>> resolvePublicFallback(
    BuildContext context,
    Map<String, dynamic> resultData, {
    bool legacyCandidateTitles = false,
  }) async {
    if (resultData['publicFallback'] != true) {
      return {};
    }

    final clubName = resultData['publicClubName']?.toString().trim() ?? '';
    final teamLabel = resultData['publicTeamLabel']?.toString().trim() ?? '';
    final leaderLabel =
        resultData['publicLeaderLabel']?.toString().trim() ?? '';
    if (clubName.isEmpty || teamLabel.isEmpty) {
      return {};
    }

    final resolved = await TeamDbuRepository.resolvePublicTeam(
      clubName: clubName,
      teamLabel: teamLabel,
      leaderLabel: leaderLabel,
    );
    if (!context.mounted) {
      return {};
    }

    final leaderMatches = resolved.teams
        .where((team) => team.leaderMatchScore > 0)
        .toList(growable: false);
    final candidates = leaderMatches.isNotEmpty
        ? leaderMatches
        : resolved.teams
            .where((team) => team.matchScore > 0)
            .toList(growable: false);
    if (candidates.isEmpty) {
      // DBU lists no pool for this team right now (e.g. a team between its
      // autumn and spring season): say so, and let the user look themselves.
      final searchManually =
          await _offerManualSearchWhenNothingFound(context, teamLabel);
      if (!searchManually || !context.mounted) return {};
      return _manualSelection(context, resultData, clubName);
    }

    if (legacyCandidateTitles) {
      // Debug import simulation: behave as app versions before the fix did.
      final selected = candidates.length == 1
          ? candidates.first
          : (await _choosePublicCandidate(
              context,
              candidates,
              legacyTitle: teamLabel,
            ))
              ?.team;
      return selected == null ? {} : _resolvedFrom(resultData, selected);
    }

    // Even a single suggestion is confirmed: a namesake pool (e.g. another
    // age group) must not be imported without the user seeing it.
    final _PublicChoice? choice;
    if (candidates.length == 1) {
      choice = await _confirmSingleCandidate(context, candidates.first);
    } else {
      choice = await _choosePublicCandidate(context, candidates);
    }
    if (choice == null || !context.mounted) return {};

    final team = choice.team;
    if (team != null) return _resolvedFrom(resultData, team);

    AppAnalytics.logEvent(
      'dbu_suggestion_rejected',
      parameters: {'candidate_count': candidates.length},
    );
    return _manualSelection(context, resultData, clubName);
  }

  static Map<String, dynamic> _resolvedFrom(
    Map<String, dynamic> resultData,
    DbuPublicClubTeam selected,
  ) {
    return {
      ...resultData,
      'dbuTeamId': selected.dbuTeamId,
      'dbuPoolId': selected.dbuPoolId,
      'dbuTeamLabel': selected.seriesName,
      'seriesName': selected.seriesName,
      'poolLabel': selected.poolLabel,
      'publicResolvedFromPlayerFallback': true,
      'publicLeaderNames': selected.leaderNames,
    };
  }

  /// Opens the manual team search; returns the import context of the pool the
  /// user confirmed there, or `{}` when they left without picking one.
  static Future<Map<String, dynamic>> _manualSelection(
    BuildContext context,
    Map<String, dynamic> resultData,
    String clubName,
  ) async {
    final selection = await DbuTeamSearchPage.open(
      context,
      initialClubName: clubName,
    );
    if (selection == null) return {};

    AppAnalytics.logEvent('dbu_manual_team_selected');
    final pool = selection.pool;
    return {
      ...resultData,
      'dbuTeamId': pool.dbuTeamId,
      'dbuPoolId': pool.dbuPoolId,
      'dbuTeamLabel': pool.seriesName,
      'seriesName': pool.seriesName,
      'poolLabel': pool.poolLabel,
      'publicResolvedFromPlayerFallback': true,
      'publicManuallySelected': true,
      'publicLeaderNames': selection.team.leaderNames,
    };
  }

  static Future<bool> _offerManualSearchWhenNothingFound(
    BuildContext context,
    String teamLabel,
  ) async {
    final searchManually = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.uiDbuNoCurrentProgramTitle),
          content: Text(l10n.uiDbuNoCurrentProgram(teamLabel)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.commonOk),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.uiDbuFindTeamYourself),
            ),
          ],
        );
      },
    );
    return searchManually == true;
  }

  static Future<_PublicChoice?> _confirmSingleCandidate(
    BuildContext context,
    DbuPublicClubTeam candidate,
  ) {
    return showDialog<_PublicChoice>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(l10n.uiDbuIsThisYourTeam),
          content: Text(
            [
              _seasonRowLabel(candidate),
              if (candidate.leaderNames.isNotEmpty)
                l10n.uiTeamLeaderNames(candidate.leaderNames.join(', ')),
            ].join('\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext)
                  .pop(const _PublicChoice.searchManually()),
              child: Text(l10n.uiDbuNotOurTeam),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext)
                  .pop(_PublicChoice.team(candidate)),
              child: Text(l10n.uiDbuImportThisTeam),
            ),
          ],
        );
      },
    );
  }

  static Future<_PublicChoice?> _choosePublicCandidate(
    BuildContext context,
    List<DbuPublicClubTeam> candidates, {
    String? legacyTitle,
  }) {
    return showDialog<_PublicChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.uiChooseDbuTeam),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: candidates.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final candidate = candidates[index];
              final details = [
                if (candidate.leaderNames.isNotEmpty)
                  AppLocalizations.of(context)!.uiTeamLeaderNames(
                    candidate.leaderNames.join(', '),
                  ),
                if (legacyTitle != null) _seasonRowLabel(candidate),
              ];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                // Every candidate came from the same Mit DBU label, so show
                // the DBU pool itself to tell them apart.
                title: Text(legacyTitle ?? _seasonRowLabel(candidate)),
                subtitle: details.isEmpty ? null : Text(details.join('\n')),
                onTap: () => Navigator.of(dialogContext)
                    .pop(_PublicChoice.team(candidate)),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(AppLocalizations.of(context)!.fineBoxDeleteCancel),
          ),
          if (legacyTitle == null)
            TextButton(
              onPressed: () => Navigator.of(dialogContext)
                  .pop(const _PublicChoice.searchManually()),
              child: Text(AppLocalizations.of(context)!.uiDbuTeamNotListed),
            ),
        ],
      ),
    );
  }

  static String _seasonRowLabel(DbuPublicClubTeam team) {
    if (team.poolLabel.isEmpty) return team.seriesName;
    return '${team.seriesName} · ${team.poolLabel}';
  }

  static String _seasonName(Map<String, dynamic> resultData) {
    final season = resultData['season']?.toString().trim();
    if (season != null && season.isNotEmpty) {
      return season;
    }

    final firstMatchDate = DateTime.now();
    return '${_seasonLabel(firstMatchDate.month)} ${firstMatchDate.year}';
  }

  static String _seasonLabel(int month) {
    if (month >= 3 && month <= 5) return currentL10n.uiSpring;
    if (month >= 6 && month <= 8) return currentL10n.uiSummer;
    if (month >= 9 && month <= 11) return currentL10n.uiAutumn;
    return currentL10n.uiWinter;
  }
}
