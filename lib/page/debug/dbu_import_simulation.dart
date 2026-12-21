import 'dart:convert';

import 'package:kopa/component/adaptive/app_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kopa/navigation/app_router.dart';
import 'package:kopa/page/profile/dbu_calendar_import_flow.dart';

// Debug-only simulation of the Mit DBU import (kDebugMode). It runs the real
// scraper script from the backend inside the real DbuWebviewPage, but on fixed
// Mit DBU pages instead of mit.dbu.dk, then resolves the team through the
// backend's public DBU lookup exactly like a real import. It stops before
// anything is imported and shows which DBU pool would have been used.
//
// The pages mirror the case Magnus reported: a player on "IFH Herre - Hold 1,
// 2 and 3" at Frem Hellebæk. Svend Djurhuus is the public DBU leader of the
// VinterBOLD Herresenior S3-S4 pool; the Hold 1 and Hold 3 leaders are made up.

/// A fixed page served to the DBU webview instead of mit.dbu.dk.
class DbuFixturePage {
  final String url;
  final String html;

  const DbuFixturePage({required this.url, required this.html});
}

/// Replaces mit.dbu.dk in [DbuWebviewPage] with fixed pages.
class DbuWebviewFixture {
  final DbuFixturePage startPage;

  /// Team pages, keyed by the Mit DBU postback target that opens them.
  final Map<String, DbuFixturePage> teamPages;

  /// Behave like app versions released before the team picker: the
  /// choose_team message is ignored, so the Mit DBU page is shown instead.
  final bool simulateLegacyApp;

  const DbuWebviewFixture({
    required this.startPage,
    required this.teamPages,
    this.simulateLegacyApp = false,
  });
}

enum DbuImportScenario {
  newApp(
    'New app: three teams',
    'The app asks which Mit DBU team to import. Pick Hold 2.',
  ),
  legacyApp(
    'Current app + new backend',
    'Old app behaviour: the Mit DBU list appears, tap Hold 2 on it. '
        'The candidate popup uses the old titles.',
  ),
  singleTeam(
    'One team on Mit DBU',
    'Only Hold 2: it opens automatically, as before.',
  );

  final String title;
  final String description;

  const DbuImportScenario(this.title, this.description);
}

class DbuImportSimulation {
  static const _clubName = 'Frem Hellebæk';

  static const _teams = [
    _FixtureTeam('hold1', 'IFH Herre - Hold 1', 'Peter Holm'),
    _FixtureTeam('hold2', 'IFH Herre - Hold 2', 'Svend Djurhuus'),
    _FixtureTeam('hold3', 'IFH Herre - Hold 3', 'Jonas Krogh'),
  ];

  static DbuWebviewFixture fixtureFor(DbuImportScenario scenario) {
    final teams = scenario == DbuImportScenario.singleTeam
        ? _teams.where((team) => team.key == 'hold2').toList()
        : _teams;

    return DbuWebviewFixture(
      startPage: DbuFixturePage(
        url: 'https://mit.dbu.dk/MyTeam/MyTeams.aspx',
        html: _myTeamsHtml(teams),
      ),
      teamPages: {
        for (final team in teams)
          team.key: DbuFixturePage(
            url: 'https://mit.dbu.dk/MyTeam/MyTeam.aspx',
            html: _teamHtml(team),
          ),
      },
      simulateLegacyApp: scenario == DbuImportScenario.legacyApp,
    );
  }

  static Future<void> run(
    BuildContext context,
    DbuImportScenario scenario,
  ) async {
    final raw = await context.push<String>(
      AppRouter.dbuWebview,
      extra: fixtureFor(scenario),
    );
    if (!context.mounted) return;
    if (raw == null) {
      await _showResult(context, 'The webview closed without a result.');
      return;
    }

    final scraped = jsonDecode(raw) as Map<String, dynamic>;
    Map<String, dynamic> resolved;
    try {
      resolved = await DbuCalendarImportFlow.resolvePublicFallback(
        context,
        scraped,
        legacyCandidateTitles: scenario == DbuImportScenario.legacyApp,
      );
    } catch (error) {
      if (context.mounted) {
        await _showResult(context, 'Backend lookup failed:\n$error');
      }
      return;
    }
    if (!context.mounted) return;

    final scrapedLines = [
      'Club: ${scraped['publicClubName']}',
      'Team: ${scraped['publicTeamLabel']}',
      'Leader: ${scraped['publicLeaderLabel']}',
    ].join('\n');
    await _showResult(
      context,
      resolved.isEmpty
          ? 'Scraped from Mit DBU:\n$scrapedLines\n\n'
              'No DBU pool chosen: no candidates, or the popup was cancelled.'
          : 'Scraped from Mit DBU:\n$scrapedLines\n\n'
              'Would import:\n${resolved['seriesName']} · '
              '${resolved['poolLabel']}\n'
              'DBU ${resolved['dbuTeamId']}_${resolved['dbuPoolId']}',
    );
  }

  static Future<void> _showResult(BuildContext context, String message) {
    return showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog.adaptive(
        title: const Text('DBU import simulation'),
        content: Text(message),
        actions: [
          AppDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Mirrors Mit DBU's MyTeams.aspx: one row per team, with a postback link
  // in the "Holdnavn" column and the club in "Klub".
  static String _myTeamsHtml(List<_FixtureTeam> teams) {
    final rows = teams.asMap().entries.map((entry) {
      final team = entry.value;
      return '<tr>'
          '<td><a id="cphMain_rgPlayer_ctl0${entry.key}_lnkTeamName" '
          'href="javascript:__doPostBack(\'${team.key}\',\'\')">'
          '${team.label}</a></td>'
          '<td>Spiller</td><td>$_clubName</td></tr>';
    }).join();

    return _page(
      'Mine hold',
      '<h3>Mine hold (fixture)</h3>'
          '<table border="1" cellpadding="12">'
          '<tr><th>Holdnavn</th><th>Rolle</th><th>Klub</th></tr>'
          '$rows</table>',
    );
  }

  // Mirrors a Mit DBU team page, and answers the scraper's fetch of
  // TeamPersonPlayerList.aspx with the team's leader and a player.
  static String _teamHtml(_FixtureTeam team) {
    final personList = '<table><tr><th>Navn</th><th>Rolle</th></tr>'
        '<tr><td>${team.leader}</td><td>Holdleder</td></tr>'
        '<tr><td>Test Spiller</td><td>Spiller</td></tr></table>';

    return _page(
      team.label,
      '<h3><span id="cphMain_lblClubName">$_clubName</span></h3>'
      '<p><span id="cphMain_lblTeam">${team.label}</span> (fixture)</p>'
      '<script>'
      'window.fetch = function() {'
      '  return Promise.resolve({ ok: true, status: 200,'
      '    text: function() { return Promise.resolve('
      '${jsonEncode(personList)}); } });'
      '};'
      '</script>',
    );
  }

  static String _page(String title, String body) {
    return '<!DOCTYPE html><html><head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width, initial-scale=1">'
        '<title>$title</title>'
        '<style>body{font-family:sans-serif;padding:16px}'
        'td,th{text-align:left}a{font-size:18px}</style>'
        '<script>'
        'window.__doPostBack = function(target) {'
        '  DbuFixtureChannel.postMessage(target);'
        '};'
        '</script></head><body>$body</body></html>';
  }
}

class _FixtureTeam {
  final String key;
  final String label;
  final String leader;

  const _FixtureTeam(this.key, this.label, this.leader);
}

/// Home-screen entry point for the simulation; renders nothing in release.
class DbuImportSimulationButton extends StatelessWidget {
  const DbuImportSimulationButton({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    return OutlinedButton.icon(
      icon: const Icon(Icons.bug_report_outlined),
      label: const Text('Debug: simulate DBU import'),
      onPressed: () async {
        final scenario = await showModalBottomSheet<DbuImportScenario>(
          context: context,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final scenario in DbuImportScenario.values)
                  ListTile(
                    title: Text(scenario.title),
                    subtitle: Text(scenario.description),
                    onTap: () => Navigator.of(sheetContext).pop(scenario),
                  ),
              ],
            ),
          ),
        );
        if (scenario != null && context.mounted) {
          await DbuImportSimulation.run(context, scenario);
        }
      },
    );
  }
}
