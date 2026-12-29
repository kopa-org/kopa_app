import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/repository/team_dbu_repository.dart';

/// Lets a new team leader log in at DBU and returns the team's data, or null
/// when nothing was fetched.
Future<Map<String, dynamic>?> importTeamFromDbu(BuildContext context) async {
  final result = await context.push<String>(AppRouter.dbuWebview);
  if (result == null) return null;

  final data = jsonDecode(result) as Map<String, dynamic>;
  if (!context.mounted) return data;
  return _resolvePublicDbuFallback(context, data);
}

/// The best name for the team in DBU's [dbuData], or an empty string.
String suggestedDbuTeamName(Map<String, dynamic> dbuData) {
  for (final key in [
    'clubName',
    'publicClubName',
    'suggestedTeamName',
    'teamName',
    'teamLabel',
    'publicTeamLabel',
    'dbuTeamLabel',
  ]) {
    final value = dbuData[key] as String?;
    if (value != null && value.trim().isNotEmpty) {
      return value.trim();
    }
  }

  return '';
}

Future<Map<String, dynamic>> _resolvePublicDbuFallback(
  BuildContext context,
  Map<String, dynamic> data,
) async {
  if (data['publicFallback'] != true ||
      (data['dbuTeamId'] != null && data['dbuPoolId'] != null)) {
    return data;
  }

  final clubName = data['publicClubName']?.toString().trim() ?? '';
  final teamLabel = data['publicTeamLabel']?.toString().trim() ?? '';
  final leaderLabel = data['publicLeaderLabel']?.toString().trim() ?? '';
  if (clubName.isEmpty || teamLabel.isEmpty) {
    return data;
  }

  try {
    final resolved = await TeamDbuRepository.resolvePublicTeam(
      clubName: clubName,
      teamLabel: teamLabel,
      leaderLabel: leaderLabel,
    );
    _logPublicDbuMatches(
      clubName: clubName,
      teamLabel: teamLabel,
      leaderLabel: leaderLabel,
      teams: resolved.teams,
    );
    if (!context.mounted) {
      return data;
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
      return data;
    }

    final selected = candidates.length == 1
        ? candidates.first
        : await _choosePublicDbuCandidate(context, candidates,
            teamLabel: teamLabel);
    if (selected == null) {
      return data;
    }

    return {
      ...data,
      'clubName': clubName,
      'dbuTeamId': selected.dbuTeamId,
      'dbuPoolId': selected.dbuPoolId,
      'dbuTeamLabel': selected.seriesName,
      'seriesName': selected.seriesName,
      'poolLabel': selected.poolLabel,
      'suggestedTeamName': data['suggestedTeamName'] ?? teamLabel,
      'publicResolvedFromPlayerFallback': true,
      'publicLeaderNames': selected.leaderNames,
    };
  } catch (error) {
    debugPrint('DBU public fallback resolution failed: $error');
    return data;
  }
}

void _logPublicDbuMatches({
  required String clubName,
  required String teamLabel,
  required String leaderLabel,
  required List<DbuPublicClubTeam> teams,
}) {
  debugPrint(
    jsonEncode({
      'operation': 'dbu_public_matches',
      'clubName': clubName,
      'teamLabel': teamLabel,
      'leaderLabel': leaderLabel,
      'count': teams.length,
      'teams': teams
          .map(
            (team) => {
              'dbuTeamId': team.dbuTeamId,
              'dbuPoolId': team.dbuPoolId,
              'seriesName': team.seriesName,
              'poolLabel': team.poolLabel,
              'matchScore': team.matchScore,
              'leaderMatchScore': team.leaderMatchScore,
              'combinedScore': team.combinedScore,
              'leaderNames': team.leaderNames,
              'url': team.url,
            },
          )
          .toList(growable: false),
    }),
  );
}

Future<DbuPublicClubTeam?> _choosePublicDbuCandidate(
    BuildContext context, List<DbuPublicClubTeam> candidates,
    {required String teamLabel}) {
  final l10n = AppLocalizations.of(context)!;
  return showAppChoiceDialog<DbuPublicClubTeam>(
    context: context,
    title: l10n.uiChooseDbuTeam,
    cancelLabel: l10n.fineBoxDeleteCancel,
    choices: [
      for (final candidate in candidates)
        AppDialogChoice(
          value: candidate,
          title: teamLabel,
          subtitle: [
            if (candidate.leaderNames.isNotEmpty)
              l10n.uiTeamLeaderNames(candidate.leaderNames.join(', ')),
            _seasonRowLabel(candidate),
          ].join('\n'),
        ),
    ],
  );
}

String _seasonRowLabel(DbuPublicClubTeam team) {
  if (team.poolLabel.isEmpty) return team.seriesName;
  return '${team.seriesName} · ${team.poolLabel}';
}
